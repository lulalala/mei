require 'rails_helper'

# Looks at a remote image without downloading it. Every request goes through
# SsrfFilter, which refuses private, loopback and link-local addresses.
RSpec.describe RemoteImageChecker do
  # A response whose body is handed out in small chunks, like a socket would.
  class FakeResponse < Net::HTTPOK
    attr_reader :bytes_read

    def initialize(body, headers = {})
      super('1.1', '200', 'OK')
      @fake_body = body.b
      @bytes_read = 0
      headers.each { |name, value| self[name] = value }
    end

    def read_body
      @fake_body.scan(/.{1,1024}/m).each do |chunk|
        @bytes_read += chunk.bytesize
        yield chunk
      end
    end
  end

  def png_bytes
    Base64.decode64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==')
  end

  def serve(response)
    allow(SsrfFilter).to receive(:get) { |*, &block| block.call(response); response }
  end

  describe 'a reachable image' do
    let(:url) { 'http://images.example.com/a.png' }

    it 'reports its type from the file contents, not the url or headers' do
      serve(FakeResponse.new(png_bytes, 'Content-Type' => 'text/plain'))

      expect(described_class.new('http://images.example.com/not-an-image.txt').type).to eq(:png)
    end

    it 'reports the content length header' do
      serve(FakeResponse.new(png_bytes, 'Content-Length' => '123456'))

      expect(described_class.new(url).content_length).to eq(123_456)
    end

    it 'has no content length when the server does not say' do
      serve(FakeResponse.new(png_bytes))

      expect(described_class.new(url).content_length).to be_nil
    end

    it 'does not read the whole body of a big file' do
      response = FakeResponse.new(png_bytes + ('x' * 5.megabytes), 'Content-Length' => 5.megabytes.to_s)
      serve(response)

      described_class.new(url).type

      expect(response.bytes_read).to be < 100.kilobytes
    end
  end

  describe 'something that is not an image' do
    it 'has no type for html' do
      serve(FakeResponse.new('<html><body>hello</body></html>'))

      expect(described_class.new('http://example.com/').type).to be_nil
    end

    it 'has no type for an error page' do
      response = Net::HTTPNotFound.new('1.1', '404', 'Not Found')
      allow(SsrfFilter).to receive(:get) { |*, &block| block.call(response); response }

      expect(described_class.new('http://example.com/missing.png').type).to be_nil
    end

    it 'has no type when the request fails' do
      allow(SsrfFilter).to receive(:get).and_raise(Errno::ECONNREFUSED)

      expect(described_class.new('http://example.com/a.png').type).to be_nil
    end

    it 'has no type when the request times out' do
      allow(SsrfFilter).to receive(:get).and_raise(Net::ReadTimeout)

      expect(described_class.new('http://example.com/a.png').type).to be_nil
    end

    it 'has no type for a malformed url' do
      expect(described_class.new('not a url').type).to be_nil
      expect(described_class.new('').type).to be_nil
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
    ].each do |url|
      it "refuses #{url}" do
        checker = described_class.new(url)

        expect(checker.type).to be_nil
        expect(checker.content_length).to be_nil
      end
    end

    it 'does not open a connection to a loopback listener' do
      listener = TCPServer.new('127.0.0.1', 0)

      described_class.new("http://127.0.0.1:#{listener.addr[1]}/internal").type

      expect(IO.select([listener], nil, nil, 0.3)).to be_nil
    ensure
      listener.close
    end

    it 'refuses schemes other than http and https' do
      expect(described_class.new('ftp://example.com/a.png').type).to be_nil
      expect(described_class.new('file:///etc/passwd').type).to be_nil
    end

    it 'refuses a redirect to a private address, without connecting to it' do
      redirect = Net::HTTPFound.new('1.1', '302', 'Found')
      redirect['Location'] = 'http://169.254.169.254/latest/meta-data/'

      # Only the first hop (a hostname) is made to resolve to a public address.
      # The redirect target is a literal private IP, which the real filter must refuse.
      allow(SsrfFilter).to receive(:get).and_wrap_original do |original, url, options = {}, &block|
        resolver = lambda do |host|
          host == 'redirector.example.com' ? [IPAddr.new('93.184.216.34')] : SsrfFilter::DEFAULT_RESOLVER.call(host)
        end
        original.call(url, options.merge(resolver: resolver), &block)
      end

      connected_to = []
      allow(Net::HTTP).to receive(:start) do |host, *, **options, &block|
        connected_to << options[:ipaddr]
        http = double('http')
        allow(http).to receive(:request) { |*, &blk| blk&.call(redirect); redirect }
        block.call(http)
      end

      expect(described_class.new('http://redirector.example.com/a.png').type).to be_nil
      expect(connected_to).to eq(['93.184.216.34']) # the first hop only; never 169.254.169.254
    end
  end
end
