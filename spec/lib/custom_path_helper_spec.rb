require 'rails_helper'

# config/initializers/custom_path_helper.rb: a post has no page of its own,
# so its url is its topic's, with an anchor to the post (unless it is the
# first one, which is the topic itself).
RSpec.describe CustomPathHelper do
  let(:board) { FactoryBot.create(:board) }
  let(:topic) { FactoryBot.create(:topic, board: board) }
  let!(:first_post) { Post.create!(topic: topic, content: 'one') }
  let!(:second_post) { Post.create!(topic: topic, content: 'two') }
  let(:routes) { Rails.application.routes.url_helpers }
  let(:scope) { { board: board.seo_name, host: 'example.test' } }

  describe 'post_path' do
    it 'is the first post, the topic itself' do
      expect(routes.post_path(first_post, board: board.seo_name)).to eq("/#{board.seo_name}/topics/#{topic.id}")
    end

    it 'anchors any other post' do
      expect(routes.post_path(second_post, board: board.seo_name))
        .to eq("/#{board.seo_name}/topics/#{topic.id}#p-#{topic.id}-2")
    end
  end

  describe 'post_url' do
    it 'is the topic url for the first post' do
      expect(routes.post_url(first_post, scope)).to eq("http://example.test/#{board.seo_name}/topics/#{topic.id}")
    end

    it 'anchors any other post' do
      expect(routes.post_url(second_post, scope))
        .to eq("http://example.test/#{board.seo_name}/topics/#{topic.id}#p-#{topic.id}-2")
    end
  end

  it 'does not change the options hash it is given' do
    options = { board: board.seo_name, host: 'example.test' }

    routes.post_url(second_post, options)
    routes.post_path(second_post, options)

    expect(options).to eq(board: board.seo_name, host: 'example.test')
  end
end
