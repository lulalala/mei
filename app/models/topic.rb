class Topic < ApplicationRecord
  belongs_to :board, inverse_of: :topics
  has_many :posts, inverse_of: :topic, dependent: :destroy

  nilify_blanks

  before_create :set_bumped_at
  def set_bumped_at
    self.bumped_at = Time.now
  end

  after_commit :queue_after_commit_callback, on: :create
  def queue_after_commit_callback
    TopicCallbackJob.perform_later self
  end

  # Whether the middle posts are hidden on listings (see Omit and the board's reply_omit_condition).
  def omittable?
    Omit.omit?(
      posts.size - 1,
      board.reply_omit_condition.dig(:n_recent_only),
      board.reply_omit_condition.dig(:avoid_only_n_hidden)
    )
  end

  def bump
    now = Time.now
    update_columns(
      updated_at: now,
      bumped_at: now,
    )
  end

  def increment_pos
    update_columns(
      max_pos: max_pos + 1
    )
  end
end
