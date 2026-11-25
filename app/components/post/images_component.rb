class Post::ImagesComponent < ApplicationComponent
  def initialize(post:)
    @images = post.images.where(remote_url: nil).to_a
  end

  def render?
    @images.any?
  end
end
