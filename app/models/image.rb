class Image < ApplicationRecord
  belongs_to :post, inverse_of: :images, optional: true

  mount_uploader :image, ImageUploader

  validate :pre_upload_check
  def pre_upload_check
    if @invalid_reason.present?
      errors.add(:image, @invalid_reason)
    end
  end

  # Fetches the image at +url+ (see RemoteImageFetcher for what is refused
  # and why), then stores it like an upload. The reason a url was refused is
  # kept for the validation below.
  def remote_image_url=(url)
    self.remote_url = url
    @invalid_reason = nil

    RemoteImageFetcher.new(url).fetch do |download|
      if download.success?
        self.image = CarrierWave::SanitizedFile.new(
          tempfile: download.file, filename: remote_filename(url, download.type)
        )
      else
        @invalid_reason = download.error
      end
    end
  end

  # @return total size in bytes of the original and its versions
  def file_size
    [image, *image.versions.values].sum(&:size)
  end

private

  # The file name of the url, with an extension if it has none: the
  # uploader's processing and its stored name go by the file's real type.
  def remote_filename(url, type)
    name = CGI.unescape(File.basename(URI.parse(url.to_s).path.to_s)).presence || 'image'
    File.extname(name).present? ? name : "#{name}.#{type}"
  end
end
