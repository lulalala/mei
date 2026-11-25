class TopicsController < ApplicationController
  before_action :set_topic, only: [:show, :omitted]

  # GET /topics
  def index
    @topics = @board.topics.order(bumped_at: :desc).
      page(params[:page]).
      per(@board.config.dig(:pagination, :per_page))
  end

  # GET /topics/1
  def show
  end

  # GET /topics/1/omitted
  def omitted
    render layout:false
  end

private

  # Use callbacks to share common setup or constraints between actions.
  def set_topic
    @topic = Topic.find(params[:id])
  end
end
