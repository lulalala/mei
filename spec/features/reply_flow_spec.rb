require 'rails_helper'

# Reading and replying to a topic: omitted-post expansion (fetch_omitted.coffee),
# the ajax reply form (reply.coffee) and the form submit/reload (topics.coffee).
RSpec.describe 'Replying to a topic', type: :feature, js: true do
  let(:board) { FactoryBot.create(:board) }
  # 9 posts: first + 3 omitted + 5 most recent (board shows 5 recent, hides >2)
  let!(:topic) do
    FactoryBot.create(:topic, board: board, title: 'long thread').tap do |t|
      9.times { |i| Post.create!(topic: t, content: "post number #{i + 1}") }
    end
  end

  before { visit "/#{board.seo_name}" }

  # The page reloads after a successful post; Chrome can raise this while the
  # old document is being replaced. Retry until the new one answers.
  def after_reload
    tries = 0
    begin
      yield
    rescue Selenium::WebDriver::Error::UnknownError => e
      raise unless e.message.include?('does not belong to the document') && (tries += 1) < 5
      sleep 0.2
      retry
    end
  end

  def post_el(pos)
    find("article.post[data-pos='#{pos}']")
  end

  describe 'omitted posts' do
    it 'shows only the first and recent posts, then loads the rest' do
      expect(page).to have_css('.notice', text: '3 posts omitted')
      expect(page).to have_css('article.post', count: 6)

      click_link 'view all'

      expect(page).to have_css('article.post', count: 9)
      expect(page).not_to have_css('.notice')
      expect(page).to have_css('article.post[data-pos="4"]', text: 'post number 4')
    end
  end

  describe 'reply form' do
    it 'opens on the first post without quoting' do
      post_el(1).click_link 'Reply'

      within('#reply-container') do
        expect(page).to have_field('post_content', with: '')
      end
    end

    it 'quotes the post being replied to and hides on request' do
      post_el(1).click_link 'Reply'
      expect(page).to have_css('#reply-container')

      post_el(9).click_link 'Reply'
      expect(find('#reply-container textarea').value).to eq("> 9\n")

      find('a.hide-link').click # anchor without href, so not a Capybara link
      expect(page).not_to have_css('#reply-container', visible: true)
    end

    it 'posts a reply linked to the quoted post' do
      post_el(9).click_link 'Reply'
      within('#reply-container') do
        fill_in 'post_content', with: "> 9\nthanks for that", fill_options: { clear: :none }
        click_button 'Create Post'
      end

      after_reload { expect(page).to have_css('article.post', text: 'thanks for that') }
      reply = Post.order(:pos).last
      expect(reply.pos).to eq(10)
      expect(reply.parents.map(&:pos)).to eq([9])
    end

    it 'reports an error when the reply is empty' do
      post_el(9).click_link 'Reply'
      within('#reply-container') do
        fill_in 'post_content', with: ''
        click_button 'Create Post'
      end

      expect(page).to have_css('.unobtrusive-flash-error', text: /content/i)
      expect(Post.count).to eq(9)
    end
  end

  it 'offers no reply link on a locked topic' do
    topic.update!(locked: true)
    visit "/#{board.seo_name}"

    expect(page).to have_css('article.post')
    expect(page).not_to have_link('Reply')
  end
end
