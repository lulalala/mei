# Downloads a remote image, safely, in a single request.
#
# Anyone can make the server fetch a URL by pasting it into a post, so:
#
# * Every request goes through SsrfFilter, which resolves the host first and
#   refuses private, loopback and link-local addresses, including when a
#   redirect points to one. Only http(s) is allowed.
# * The body is streamed to a tempfile, never held in memory, and the
#   download stops as soon as it passes MAX_BYTES. The size a server
#   announces is only a claim, so the limit is enforced on what arrives.
# * The type comes from the file's own first bytes (not the url or the
#   headers); a non-image is dropped after SNIFF_BYTES.
# * The whole download must finish within the time limit, so a server that
#   drips data slowly cannot hold a worker.
#
# Any failure (blocked address, timeout, error page, not http) is reported
# as :invalid_image_file; a file that is too big as :file_size_too_big.
class RemoteImageFetcher
  MAX_BYTES = 5.megabytes
  # Enough for FastImage to recognise every supported format.
  SNIFF_BYTES = 16.kilobytes

  # FastImage (2.x) recognises these, but nothing downstream can process or
  # display them yet (ImageMagick delegates, browsers), and ImageMagick would
  # raise on the file. Refused, as they were before FastImage learned them.
  # A stop-gap: an explicit list of accepted types should replace this
  # (https://github.com/lulalala/mei/issues/22).
  NOT_YET_SUPPORTED = %i[avif heic jxl].freeze

  Result = Struct.new(:file, :type, :error) do
    def success?
      error.nil?
    end
  end

  FAILURES = [
    SsrfFilter::Error, URI::InvalidURIError, SocketError, SystemCallError,
    Timeout::Error, OpenSSL::SSL::SSLError, Net::ProtocolError, EOFError, IOError
  ].freeze

  # @param url [String]
  # @param timeout [Numeric] seconds to open the connection and to wait for each read
  # @param time_limit [Numeric] seconds the whole download may take
  # @param max_redirects [Integer]
  def initialize(url, timeout: 2, time_limit: 10, max_redirects: 3)
    @url = url.to_s
    @timeout = timeout
    @time_limit = time_limit
    @max_redirects = max_redirects
  end

  # Downloads the image and yields a Result: on success, the tempfile
  # (rewound, binary) and its type (:jpeg, :png, :gif ...). The tempfile is
  # deleted when the block returns.
  #
  # @yieldparam result [Result]
  def fetch
    file = Tempfile.new('remote-image', binmode: true)
    type, error = download(file)
    result = error ? Result.new(nil, nil, error) : Result.new(file.tap(&:rewind), type, nil)
    yield result
  ensure
    file&.close!
  end

private

  # Writes the body to file.
  # @return [Array(Symbol, Symbol)] the type, or the error
  def download(file)
    type = error = nil
    total = 0
    head = String.new(encoding: Encoding::BINARY)
    deadline = now + @time_limit

    catch(:stop) do
      SsrfFilter.get(
        @url,
        max_redirects: @max_redirects,
        http_options: { open_timeout: @timeout, read_timeout: @timeout }
      ) do |response|
        next unless response.is_a?(Net::HTTPSuccess) # redirects are followed by SsrfFilter

        announced = Integer(response['Content-Length'], exception: false)
        if announced && announced > MAX_BYTES
          error = :file_size_too_big
          throw :stop
        end

        response.read_body do |chunk|
          total += chunk.bytesize
          if total > MAX_BYTES
            error = :file_size_too_big
            throw :stop
          end
          if now > deadline
            error = :invalid_image_file
            throw :stop
          end

          file.write(chunk)
          next unless type.nil? && head.bytesize < SNIFF_BYTES

          head << chunk
          if head.bytesize >= SNIFF_BYTES
            type = sniff(head)
            error = :invalid_image_file if type.nil?
            throw :stop if error
          end
        end
      end
    end

    # A body shorter than the sniffing buffer is judged once it is complete.
    if error.nil? && type.nil?
      type = sniff(head)
      error = :invalid_image_file if type.nil?
    end
    file.flush

    [type, error]
  rescue *FAILURES
    [nil, :invalid_image_file]
  end

  # @return [Symbol, nil] the type, or nil if unrecognised or not supported yet
  def sniff(head)
    type = FastImage.type(StringIO.new(head)) if head.present?
    type unless NOT_YET_SUPPORTED.include?(type)
  end

  def now
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end
end
