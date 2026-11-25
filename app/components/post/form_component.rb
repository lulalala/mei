class Post::FormComponent < ApplicationComponent
  def initialize(topic:)
    @topic = topic
  end

  # Locked topics accept no replies, so show no form.
  def render?
    !@topic.locked?
  end

  def before_render
    @post_form = PostForm.new.from_topic(@topic)
  end
end
