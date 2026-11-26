require 'rails_helper'

# Where uploads are stored:
#   public/uploads/<id>/<unix time>_<name, up to 17 characters>.<detected type>
#   public/uploads/<id>/thumb_<same name>
RSpec.describe ImageUploader do
  let(:time) { Time.utc(2020, 1, 2, 3, 4, 5) }
  let(:stamp) { time.to_i }

  around { |example| Timecop.freeze(time) { example.run } }
  after { Image.find_each(&:remove_image!) }

  # A copy of the sample jpeg, uploaded under the given file name.
  def upload(name = 'sample.jpg')
    file = Rack::Test::UploadedFile.new(
      Rails.root.join('spec/fixtures/files/sample.jpg'), 'image/jpeg', original_filename: name
    )
    Image.create!(image: file).then { |image| Image.find(image.id) }
  end

  def expect_stored_as(image, name)
    directory = Rails.root.join("public/uploads/#{image.id}").to_s

    expect(image.read_attribute(:image)).to eq(name)
    expect(image.image.current_path).to eq("#{directory}/#{name}")
    expect(image.image.thumb.current_path).to eq("#{directory}/thumb_#{name}")
    expect(image.image.url).to eq("/uploads/#{image.id}/#{name}")
    expect(image.image.thumb.url).to eq("/uploads/#{image.id}/thumb_#{name}")
    expect(File.file?(image.image.current_path)).to eq(true)
    expect(File.file?(image.image.thumb.current_path)).to eq(true)
  end

  it 'names an upload after the time, its file name and its detected type' do
    expect_stored_as(upload, "#{stamp}_sample.jpeg")
  end

  it 'keeps only the first 17 characters of a long file name' do
    expect_stored_as(upload('abcdefghijklmnopqrstuvwxyz.jpg'), "#{stamp}_abcdefghijklmnopq.jpeg")
  end

  it 'takes the extension from the content, not the file name' do
    expect_stored_as(upload('photo.png'), "#{stamp}_photo.jpeg")
  end

  it 'names a remote image the same way' do
    serve_remote_image

    image = Image.create!(remote_image_url: 'http://images.example.com/cat.png')

    expect_stored_as(Image.find(image.id), "#{stamp}_cat.png")
  end

  it 'names the original and thumbnail alike when the clock moves on between them' do
    allow(FastImage).to receive(:type).and_wrap_original do |original, *args|
      Timecop.freeze(Time.now + 1)
      original.call(*args)
    end

    expect_stored_as(upload, "#{stamp}_sample.jpeg")
  end

  it 'keeps the name when thumbnails are recreated later' do
    image = upload
    File.delete(image.image.thumb.current_path)

    Timecop.freeze(time + 60) { image.image.recreate_versions! }

    expect(image.image.thumb.identifier).to eq("#{stamp}_sample.jpeg")
    expect_stored_as(Image.find(image.id), "#{stamp}_sample.jpeg")
  end

  it 'keeps the name when the image is saved again later' do
    image = upload

    Timecop.freeze(time + 60) { image.update!(remote_url: 'http://images.example.com/cat.png') }

    expect_stored_as(Image.find(image.id), "#{stamp}_sample.jpeg")
  end
end
