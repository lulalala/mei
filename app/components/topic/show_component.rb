class Topic::ShowComponent < ApplicationComponent
  with_collection_parameter :topic

  # @param omit [Boolean] hide the middle posts of long topics
  def initialize(topic:, omit: false)
    @topic = topic
    @posts = topic.posts.order(id: :asc).includes(:images)
    @omit = omit && topic.omittable?
  end
end
