require 'rails_helper'

RSpec.describe Image, type: :model do
  let(:file) { Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files/sample.jpg'), 'image/jpeg') }

  describe 'upload' do
    subject { Image.create!(image: file) }
    after { subject.remove_image! }

    it 'stores the file with a thumbnail and records dimensions' do
      expect(File.exist?(subject.image.current_path)).to eq(true)
      expect(File.exist?(subject.image.thumb.current_path)).to eq(true)
      expect([subject.width, subject.height]).to eq([120, 80])
      expect([subject.thumb_width, subject.thumb_height]).to eq([250, 167]) # resize_to_fit upscales
    end

    it 'reports the total size of the original and thumbnail in bytes' do
      paths = [subject.image.current_path, subject.image.thumb.current_path]
      expect(subject.file_size).to eq(paths.sum { |path| File.size(path) })
    end
  end

  describe 'a webp image' do
    let(:path) { Rails.root.join('spec/fixtures/files/sample.webp') }
    after { Image.find_each(&:remove_image!) }

    it 'is accepted as an upload, with a thumbnail' do
      image = Image.create!(image: Rack::Test::UploadedFile.new(path, 'image/webp'))

      expect(File.extname(image.image.current_path)).to eq('.webp')
      expect([image.width, image.height]).to eq([120, 80])
      expect(File.exist?(image.image.thumb.current_path)).to eq(true)
    end

    it 'is accepted from a remote url' do
      bytes = File.binread(path)
      serve_remote_image(prefix: bytes, size: bytes.bytesize)

      image = Image.new(remote_image_url: 'http://images.example.com/cat.webp')

      expect(image).to be_valid
      image.save!
      expect([image.width, image.height]).to eq([120, 80])
    end
  end

  describe 'an animated gif' do
    let(:gif) { Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files/animated.gif'), 'image/gif') }
    subject { Image.create!(image: gif) }
    after { subject.remove_image! }

    def frames(path)
      MiniMagick::Image.new(path).layers.size
    end

    it 'keeps the animation in the original' do
      expect(frames(subject.image.current_path)).to eq(2)
    end

    it 'has a still thumbnail (one frame, marked as a gif)' do
      expect(frames(subject.image.thumb.current_path)).to eq(1)
    end
  end

  it 'rejects a non-image extension' do
    txt = Rack::Test::UploadedFile.new(Rails.root.join('Gemfile'), 'text/plain')
    expect(Image.new(image: txt)).not_to be_valid
  end

  # Anyone can make the server look at a URL by pasting it into a post, so it
  # must never contact the server's own or private network.
  describe '#remote_image_url= with an internal address' do
    # A listener on the loopback interface stands in for an internal service.
    let!(:listener) { TCPServer.new('127.0.0.1', 0) }
    let(:url) { "http://127.0.0.1:#{listener.addr[1]}/internal-admin" }
    after { listener.close }

    def connection_attempted?
      !IO.select([listener], nil, nil, 0.5).nil?
    end

    it 'never sends a request to it' do
      Image.new(remote_image_url: url)

      expect(connection_attempted?).to eq(false)
    end

    it 'is rejected as not an image' do
      image = Image.new(remote_image_url: url)

      expect(image).not_to be_valid
      expect(image.errors.added?(:image, :invalid_image_file)).to eq(true)
    end
  end

  describe '#remote_image_url=' do
    let(:url) { 'http://images.example.com/cat.png' }
    after { Image.find_each(&:remove_image!) }

    it 'downloads the image and stores it like an upload' do
      serve_remote_image

      image = Image.new(remote_image_url: url)

      expect(image).to be_valid
      image.save!
      expect(File.exist?(image.image.current_path)).to eq(true)
      expect([image.width, image.height]).to eq([1, 1])
    end

    it 'remembers the source url' do
      serve_remote_image

      expect(Image.new(remote_image_url: url).remote_url).to eq(url)
    end

    it 'names the file after the url, and adds an extension when it has none' do
      serve_remote_image

      expect(Image.new(remote_image_url: 'http://images.example.com/cat.png').image.file.filename).to eq('cat.png')
      expect(Image.new(remote_image_url: 'http://images.example.com/photo').image.file.filename).to eq('photo.png')
    end

    it 'rejects files over 5MB' do
      serve_remote_image(size: 6.megabytes, headers: { 'Content-Length' => 6.megabytes.to_s })

      image = Image.new(remote_image_url: url)

      expect(image).not_to be_valid
      expect(image.errors.added?(:image, :file_size_too_big)).to eq(true)
    end

    it 'rejects content that is not an image' do
      serve_remote_image(prefix: '<html>not an image</html>')

      image = Image.new(remote_image_url: url)

      expect(image).not_to be_valid
      expect(image.errors.added?(:image, :invalid_image_file)).to eq(true)
    end

    it 'refuses a recognised format it cannot process yet, without raising' do
      serve_remote_image(prefix: "\x00\x00\x00\x1Cftypavif\x00\x00\x00\x00avifmif1miaf".b + ("\x00".b * 64))

      image = Image.new(remote_image_url: url)

      expect(image).not_to be_valid
      expect(image.errors.added?(:image, :invalid_image_file)).to eq(true)
    end

    it 'clears an earlier refusal when a good url is assigned' do
      serve_remote_image(prefix: '<html>not an image</html>')
      image = Image.new(remote_image_url: url)
      expect(image).not_to be_valid

      serve_remote_image
      image.remote_image_url = url

      expect(image).to be_valid
    end
  end
end
