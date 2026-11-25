# Looks at a remote image before it is downloaded, without downloading it:
# how big the server says it is, and what its first bytes say it is.
#
# Anyone can make the server look at a URL by pasting it into a post, so
# every request goes through SsrfFilter, which resolves the host first and
# refuses private, loopback and link-local addresses, including when a
# redirect points to one. Only the start of the body is read, and any
# failure (blocked address, timeout, error page, not http) means the
# image is unusable: both readers return nil.
class RemoteImageChecker
  # Enough for FastImage to recognise every supported format.
  SNIFF_BYTES = 16.kilobytes

  FAILURES = [
    SsrfFilter::Error, URI::InvalidURIError, SocketError, SystemCallError,
    Timeout::Error, OpenSSL::SSL::SSLError, Net::ProtocolError, EOFError, IOError
  ].freeze

  # @param url [String]
  # @param timeout [Numeric] seconds to open the connection and to wait for each read
  # @param max_redirects [Integer]
  def initialize(url, timeout: 2, max_redirects: 3)
    @url = url.to_s
    @timeout = timeout
    @max_redirects = max_redirects
  end

  # @return [Integer, nil] size announced by the server's Content-Length header
  def content_length
    inspect_remote
    @content_length
  end

  # @return [Symbol, nil] :jpeg, :png, :gif ..., recognised from the file's own bytes
  def type
    inspect_remote
    @type
  end

private

  def inspect_remote
    return if @inspected
    @inspected = true

    head = fetch_head
    @type = FastImage.type(StringIO.new(head)) if head.present?
  rescue *FAILURES
    @content_length = @type = nil
  end

  # @return [String] the first SNIFF_BYTES of the final response's body
  def fetch_head
    head = String.new(encoding: Encoding::BINARY)

    catch(:enough) do
      SsrfFilter.get(
        @url,
        max_redirects: @max_redirects,
        http_options: { open_timeout: @timeout, read_timeout: @timeout }
      ) do |response|
        next unless response.is_a?(Net::HTTPSuccess) # redirects are followed by SsrfFilter

        @content_length = Integer(response['Content-Length'], exception: false)
        response.read_body do |chunk|
          head << chunk
          throw :enough if head.bytesize >= SNIFF_BYTES # drops the connection with the rest unread
        end
      end
    end

    head
  end
end
