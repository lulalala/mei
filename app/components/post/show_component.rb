class Post::ShowComponent < ApplicationComponent
  with_collection_parameter :post

  def initialize(post:)
    @post = post
    @board = post.topic.board
  end
end
