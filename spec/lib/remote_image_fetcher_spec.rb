require 'rails_helper'

# Downloads a remote image, safely, in one request. Every request goes through
# SsrfFilter, which refuses private, loopback and link-local addresses. The
# body is streamed to a tempfile and the download stops as soon as a limit is
# hit, so a hostile server cannot make us read an unbounded amount of data.
RSpec.describe RemoteImageFetcher do
  let(:url) { 'http://images.example.com/cat.png' }

  # Runs the fetch and returns what it yielded, with the file's contents read
  # while it still exists (it is deleted afterwards).
  def fetch(target = url, **options)
    outcome = nil
    described_class.new(target, **options).fetch do |result|
      outcome = { error: result.error, type: result.type, size: result.file&.size, bytes: result.file&.read }
    end
    outcome
  end

  describe 'a reachable image' do
    it 'hands over the downloaded file and its type, read from the file contents' do
      serve_remote_image(headers: { 'Content-Type' => 'text/plain' })

      outcome = fetch('http://images.example.com/not-an-image.txt')

      expect(outcome[:error]).to be_nil
      expect(outcome[:type]).to eq(:png)
      expect(outcome[:bytes].b).to eq(FakeRemoteServer::PNG.b)
    end

    it 'keeps a body bigger than the sniffing buffer whole' do
      serve_remote_image(size: 1.megabyte)

      outcome = fetch

      expect(outcome[:error]).to be_nil
      expect(outcome[:size]).to eq(1.megabyte)
    end

    it 'deletes the temporary file afterwards' do
      serve_remote_image
      path = nil
      described_class.new(url).fetch { |result| path = result.file.path }

      expect(File.exist?(path)).to eq(false)
    end
  end

  describe 'size limit' do
    it 'accepts a file just under the limit' do
      serve_remote_image(size: described_class::MAX_BYTES)

      expect(fetch[:error]).to be_nil
    end

    it 'refuses a file the server announces as too big, without reading it' do
      responses = serve_remote_image(size: 6.megabytes, headers: { 'Content-Length' => 6.megabytes.to_s })

      expect(fetch[:error]).to eq(:file_size_too_big)
      expect(responses.sum(&:bytes_read)).to eq(0)
    end

    it 'stops reading when an unannounced body passes the limit' do
      responses = serve_remote_image(size: 50.megabytes)

      expect(fetch[:error]).to eq(:file_size_too_big)
      expect(responses.sum(&:bytes_read)).to be <= described_class::MAX_BYTES + 64.kilobytes
    end

    it 'stops reading when the server sends more than it announced' do
      responses = serve_remote_image(size: 50.megabytes, headers: { 'Content-Length' => '1000' })

      expect(fetch[:error]).to eq(:file_size_too_big)
      expect(responses.sum(&:bytes_read)).to be <= described_class::MAX_BYTES + 64.kilobytes
    end

    it 'leaves no temporary file behind when it gives up' do
      serve_remote_image(size: 50.megabytes)
      before = Dir[File.join(Dir.tmpdir, 'remote-image*')]

      fetch

      expect(Dir[File.join(Dir.tmpdir, 'remote-image*')] - before).to be_empty
    end
  end

  describe 'time limit' do
    # A server that drips data slowly would otherwise hold a worker for as
    # long as it likes, even if every single read is quick.
    it 'gives up on a download that takes too long' do
      responses = serve_remote_image(size: 4.megabytes, chunk_delay: 0.02)

      outcome = fetch(url, time_limit: 0.1)

      expect(outcome[:error]).to eq(:invalid_image_file)
      expect(responses.sum(&:bytes_read)).to be < 1.megabyte
    end
  end

  describe 'something that is not an image' do
    it 'refuses html, after reading only the start of it' do
      responses = serve_remote_image(prefix: '<html><body>hello</body></html>', size: 3.megabytes)

      expect(fetch[:error]).to eq(:invalid_image_file)
      expect(responses.sum(&:bytes_read)).to be <= described_class::SNIFF_BYTES + 16.kilobytes
    end

    # FastImage recognises these, but nothing downstream can process or show
    # them yet (ImageMagick delegates, browsers): ImageMagick would fail on
    # the file and the visitor's post with it. Refused until the allowlist of
    # accepted types decides otherwise.
    {
      avif: "\x00\x00\x00\x1Cftypavif\x00\x00\x00\x00avifmif1miaf".b,
      heic: "\x00\x00\x00\x18ftypheic\x00\x00\x00\x00heicmif1".b,
      'jpeg xl codestream': "\xFF\x0A".b,
      'jpeg xl container': "\x00\x00\x00\x0CJXL \r\n\x87\n".b
    }.each do |name, signature|
      it "refuses #{name}, which is recognised but not supported yet" do
        serve_remote_image(prefix: signature + ("\x00".b * 64))

        expect(fetch[:error]).to eq(:invalid_image_file)
      end
    end

    it 'refuses an error page' do
      response = Net::HTTPNotFound.new('1.1', '404', 'Not Found')
      allow(SsrfFilter).to receive(:get) { |*, &block| block.call(response); response }

      expect(fetch[:error]).to eq(:invalid_image_file)
    end

    it 'refuses when the request fails or times out' do
      allow(SsrfFilter).to receive(:get).and_raise(Errno::ECONNREFUSED)
      expect(fetch[:error]).to eq(:invalid_image_file)

      allow(SsrfFilter).to receive(:get).and_raise(Net::ReadTimeout)
      expect(fetch[:error]).to eq(:invalid_image_file)
    end

    it 'refuses a malformed url' do
      expect(fetch('not a url')[:error]).to eq(:invalid_image_file)
      expect(fetch('')[:error]).to eq(:invalid_image_file)
    end
  end

  # No stubs below: these go through the real SsrfFilter, with literal IPs so
  # no network is needed. They would fail with a plain HTTP client.
  describe 'addresses it must not contact' do
    [
      'http://127.0.0.1/a.png',
      'http://127.0.0.1:8080/a.png',
      'http://[::1]/a.png',
      'http://10.0.0.5/a.png',
      'http://192.168.1.1/a.png',
      'http://172.16.0.1/a.png',
      'http://169.254.169.254/latest/meta-data/',
      'http://0.0.0.0/a.png',
      'http://[::ffff:127.0.0.1]/a.png'
    ].each do |blocked|
      it "refuses #{blocked}" do
        outcome = fetch(blocked)

        expect(outcome[:error]).to eq(:invalid_image_file)
        expect(outcome[:size]).to be_nil
      end
    end

    it 'does not open a connection to a loopback listener' do
      listener = TCPServer.new('127.0.0.1', 0)

      fetch("http://127.0.0.1:#{listener.addr[1]}/internal")

      expect(IO.select([listener], nil, nil, 0.3)).to be_nil
    ensure
      listener.close
    end

    it 'refuses schemes other than http and https' do
      expect(fetch('ftp://example.com/a.png')[:error]).to eq(:invalid_image_file)
      expect(fetch('file:///etc/passwd')[:error]).to eq(:invalid_image_file)
    end

    it 'refuses a redirect to a private address, without connecting to it' do
      redirect = Net::HTTPFound.new('1.1', '302', 'Found')
      redirect['Location'] = 'http://169.254.169.254/latest/meta-data/'

      # Only the first hop (a hostname) is made to resolve to a public address.
      # The redirect target is a literal private IP, which the real filter must refuse.
      allow(SsrfFilter).to receive(:get).and_wrap_original do |original, target, options = {}, &block|
        resolver = lambda do |host|
          host == 'redirector.example.com' ? [IPAddr.new('93.184.216.34')] : SsrfFilter::DEFAULT_RESOLVER.call(host)
        end
        original.call(target, options.merge(resolver: resolver), &block)
      end

      connected_to = []
      allow(Net::HTTP).to receive(:start) do |_host, *, **options, &block|
        connected_to << options[:ipaddr]
        http = double('http')
        allow(http).to receive(:request) { |*, &blk| blk&.call(redirect); redirect }
        block.call(http)
      end

      expect(fetch('http://redirector.example.com/a.png')[:error]).to eq(:invalid_image_file)
      expect(connected_to).to eq(['93.184.216.34']) # the first hop only; never 169.254.169.254
    end
  end
end
