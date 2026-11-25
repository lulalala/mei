# The posts hidden by Topic::ShowComponent when it omits.
class Topic::OmittedComponent < ApplicationComponent
  def initialize(topic:)
    @topic = topic
    return unless topic.omittable?

    limit = topic.posts.size - 1 - topic.board.reply_omit_condition[:n_recent_only]
    @posts = topic.posts.order(id: :asc).includes(:images).offset(1).limit(limit)
  end

  def render?
    @posts.present?
  end
end
