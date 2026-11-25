require 'rails_helper'
require 'view_component/test_helpers'

RSpec.describe Topic::OmittedComponent, type: :component do
  include ViewComponent::TestHelpers

  let(:topic) { FactoryBot.create(:topic) }

  # Routes are scoped under /:board, which ApplicationController sets per request.
  before do
    allow(vc_test_controller).to receive(:default_url_options).and_return(board: topic.board.seo_name)
  end

  def add_posts(count)
    count.times { |i| Post.create!(topic: topic, content: "post #{i + 1}") }
  end

  it 'renders nothing for a short topic' do
    add_posts(3)
    expect(topic.omittable?).to eq(false)
    render_inline(described_class.new(topic: topic))
    expect(rendered_content).to be_blank
  end

  it 'renders only the posts hidden between the first and the recent ones' do
    add_posts(9) # first + 3 omitted + 5 recent
    expect(topic.omittable?).to eq(true)
    render_inline(described_class.new(topic: topic))
    expect(page).to have_css('article.post', count: 3)
    expect(page).to have_css('article.post[data-pos="2"]')
    expect(page).to have_css('article.post[data-pos="4"]')
    expect(page).not_to have_css('article.post[data-pos="5"]')
  end
end
