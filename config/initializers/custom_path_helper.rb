module CustomPathHelper
  def post_path(post, options = {})
    topic_path(post.topic, with_post_anchor(post, options))
  end

  def post_url(post, options = {})
    topic_url(post.topic, with_post_anchor(post, options))
  end

private

  # The first post is the topic itself; any other is anchored.
  # Returns a new hash: the caller's options are left alone.
  def with_post_anchor(post, options)
    post.pos == 1 ? options : options.merge(anchor: post.presenter.dom_id)
  end
end

Rails.application.routes.named_routes.url_helpers_module.send(:include, CustomPathHelper)
