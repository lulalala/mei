# Custom html stored in the view_fragments table.
class ViewFragment::ShowComponent < ApplicationComponent
  def initialize(board:, name:)
    @fragment = ViewFragment.find_by(board: board, name: name)
  end

  def render?
    @fragment.present?
  end

  def call
    @fragment.content.html_safe
  end
end
