require 'rails_helper'

# A post whose line is just a url pastes the image into the post: the
# server fetches it. This is the only place the app contacts an address
# given by a visitor, so it is exercised the way it happens, over HTTP.
RSpec.describe 'Posting an image url', type: :request do
  let(:board) { FactoryBot.create(:board) }
  let(:topic) { FactoryBot.create(:topic, board: board) }
  let(:url) { 'http://images.example.com/cat.png' }

  def reply_with(content)
    post "/#{board.seo_name}/posts", params: { post: { topic_id: topic.id, content: content } }
    Post.where(topic: topic).order(:id).last
  end

  after { Image.find_each(&:remove_image!) }

  it 'turns a line that is only an image url into the image' do
    serve_remote_image

    reply = reply_with(url)

    expect(reply.images.size).to eq(1)
    image = reply.images.first
    expect([image.width, image.height]).to eq([1, 1])
    expect(image.remote_url).to eq(url)
    expect(reply.content_html).to include('class="img"')
  end

  # There is no way to edit a post in the UI, but saving one again with the
  # same url must not download the image a second time.
  it 'reuses the image when an existing post is saved again with the same url' do
    serve_remote_image
    reply = reply_with(url)

    ActiveDecorator::ViewContext.run_with(controller.view_context) do
      expect { reply.update!(content: "#{url}\nand a second line") }.not_to change { Image.count }
    end

    expect(reply.reload.images.size).to eq(1)
    expect(reply.content_html).to include('class="img"')
  end

  it 'leaves a url that is not an image as a plain link' do
    serve_remote_image(prefix: '<html>not an image</html>')

    reply = reply_with(url)

    expect(reply.images).to be_empty
    expect(reply.content_html).to include("href=\"#{url}\"")
  end

  describe 'a file that is too big' do
    let(:limit) { 5.megabytes }

    # The size a server announces is only a claim, so the limit has to hold
    # while the body is being read, not just from the Content-Length header.
    it 'is refused when the server announces its size' do
      responses = serve_remote_image(size: 6.megabytes, headers: { 'Content-Length' => 6.megabytes.to_s })

      reply = reply_with(url)

      expect(reply.images).to be_empty
      expect(responses.sum(&:bytes_read)).to be < 100.kilobytes # never read
    end

    it 'is cut off when the server does not announce its size (chunked)' do
      responses = serve_remote_image(size: 50.megabytes)

      reply = reply_with(url)

      expect(reply.images).to be_empty
      expect(responses.sum(&:bytes_read)).to be < limit + 1.megabyte
    end

    it 'is cut off when the server announces less than it sends' do
      responses = serve_remote_image(size: 50.megabytes, headers: { 'Content-Length' => '1000' })

      reply = reply_with(url)

      expect(reply.images).to be_empty
      expect(responses.sum(&:bytes_read)).to be < limit + 1.megabyte
    end

    it 'does not leave the post without its link' do
      serve_remote_image(size: 50.megabytes)

      reply = reply_with(url)

      expect(reply.content_html).to include("href=\"#{url}\"")
    end
  end
end
