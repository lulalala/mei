require 'rails_helper'

# Creating a topic over HTTP prunes its board:
# PostsController -> PostForm -> Topic after_commit -> TopicCallbackJob -> PruneJob.
RSpec.describe 'Board pruning', type: :request do
  include ActiveJob::TestHelper

  # Room for 2 pages of 2 topics. The selector and remover come from the global config.
  let(:board) do
    FactoryBot.create(:board, config: { 'pagination' => { 'per_page' => 2, 'max_page' => 2 } }.to_yaml)
  end

  def create_topic(board, title)
    perform_enqueued_jobs do
      post "/#{board.seo_name}/posts", params: { post: { board_id: board.id, title: title, content: 'first post' } }
    end
    Topic.find_by!(title: title)
  end

  def titles(board)
    board.topics.order(:id).pluck(:title)
  end

  it 'keeps every topic while the board is within its limit' do
    (1..4).each { |i| create_topic(board, "topic #{i}") }

    expect(titles(board)).to eq(['topic 1', 'topic 2', 'topic 3', 'topic 4'])
  end

  it 'removes the oldest topic and its posts once the limit is exceeded' do
    oldest = create_topic(board, 'topic 1')
    oldest_post_ids = oldest.posts.ids
    (2..4).each { |i| create_topic(board, "topic #{i}") }

    create_topic(board, 'topic 5')

    expect(titles(board)).to eq(['topic 2', 'topic 3', 'topic 4', 'topic 5'])
    expect(Post.where(id: oldest_post_ids)).to be_empty
  end

  it 'leaves other boards alone' do
    other = FactoryBot.create(:board)
    create_topic(other, 'elsewhere')

    (1..6).each { |i| create_topic(board, "topic #{i}") }

    expect(titles(board).size).to eq(4)
    expect(titles(other)).to eq(['elsewhere'])
  end
end
