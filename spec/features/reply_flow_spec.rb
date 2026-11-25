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

    it 'puts the cursor in the text box when replying again' do
      post_el(1).click_link 'Reply'
      expect(page).to have_css('#reply-container textarea')

      # quoting another post (insertRef focuses the box) ...
      post_el(9).click_link 'Reply'
      expect(page.evaluate_script('document.activeElement.id')).to eq('post_content')

      # ... and replying to the first post again (focuses without quoting)
      page.execute_script('document.activeElement.blur()')
      post_el(1).click_link 'Reply'
      expect(page.evaluate_script('document.activeElement.id')).to eq('post_content')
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
