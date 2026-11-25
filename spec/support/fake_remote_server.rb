# A stand-in for the internet, for specs of code that fetches remote images.
#
# SsrfFilter refuses loopback addresses, so a local web server can't be used;
# SsrfFilter.get is replaced instead. The fake response behaves like a socket:
# its body is handed out in chunks, only as it is read, and can be read once
# in streaming mode (read_body with a block) or whole (body).
module FakeRemoteServer
  PNG = Base64.decode64(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='
  ).freeze

  class Response < Net::HTTPOK
    attr_reader :bytes_read

    # @param size [Integer] how many bytes the body has
    # @param prefix [String] its first bytes (the rest is filler)
    # @param chunk_delay [Numeric] seconds each chunk takes to arrive
    def initialize(prefix: PNG, size: nil, headers: {}, chunk_delay: 0)
      super('1.1', '200', 'OK')
      @prefix = prefix.b
      @size = size || @prefix.bytesize
      @bytes_read = 0
      @chunk_delay = chunk_delay
      headers.each { |name, value| self[name] = value }
    end

    def read_body(dest = nil)
      chunks = Enumerator.new do |out|
        sent = 0
        while sent < @size
          chunk = (sent.zero? ? @prefix : 'x'.b * 16.kilobytes)[0, @size - sent]
          sleep @chunk_delay if @chunk_delay > 0
          sent += chunk.bytesize
          @bytes_read += chunk.bytesize
          out << chunk
        end
      end

      if block_given?
        chunks.each { |chunk| yield chunk }
      else
        @body = chunks.to_a.join
      end
    end

    def body
      @body || read_body
    end
  end

  # Serve the same response for every url (a new one per request).
  def serve_remote_image(**response_options)
    responses = []
    allow(SsrfFilter).to receive(:get) do |url, options = {}, &block|
      response = Response.new(**response_options)
      responses << response
      options[:request_proc]&.call(Net::HTTP::Get.new(URI(url.to_s)))
      block&.call(response)
      response
    end
    responses
  end
end

RSpec.configure { |config| config.include FakeRemoteServer }
