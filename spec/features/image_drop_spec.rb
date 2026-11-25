require 'rails_helper'

# Dragging image files onto the post form's drop zone (blueimp fileupload).
# Capybara's Node#drop dispatches a real HTML5 drop event carrying the files.
RSpec.describe 'Dropping images on the post form', type: :feature, js: true do
  let(:board) { FactoryBot.create(:board) }
  let(:files) { Rails.root.join('spec/fixtures/files') }
  let(:jpg) { files.join('sample.jpg').to_s }
  let(:png) { files.join('sample2.png').to_s }
  let(:txt) { files.join('not_an_image.txt').to_s }

  let(:zone) { find('.file-section') }
  let(:image_ids) { all("input[name='post[image_ids][]']", visible: :all) }

  before do
    visit "/#{board.seo_name}"
    # blueimp prefers DataTransferItem#webkitGetAsEntry (folder support), which
    # returns null for the synthetic items Capybara builds, so no files would be
    # found. Hide it so blueimp falls back to dataTransfer.files, as for a plain
    # file drop. The folder-drop code path therefore can't be covered here.
    page.execute_script('DataTransferItem.prototype.webkitGetAsEntry = undefined')
  end
  after { Image.find_each(&:remove_image!) }

  def submit_topic(title)
    fill_in 'post_title', with: title
    fill_in 'post_content', with: 'with pictures'
    click_button 'Create Post'
    after_reload { expect(page).to have_content(title) } # page reloads after success
  end

  it 'highlights the drop zone when a drag enters the page' do
    page.execute_script("document.dispatchEvent(new Event('dragenter'))")
    expect(page).to have_css('.file-section.drag-over')
  end

  it 'uploads a single dropped file' do
    zone.drop(jpg)

    expect(page).to have_css('.file-section .status', text: '1 uploaded')
    expect(image_ids.size).to eq(1)

    submit_topic('single drop')
    expect(Post.last.images.size).to eq(1)
  end

  it 'uploads several files dropped at once' do
    zone.drop(jpg, png)

    expect(page).to have_css('.file-section .status', text: '2 uploaded')
    expect(image_ids.size).to eq(2)

    submit_topic('multi drop')
    expect(Post.last.images.map(&:width)).to match_array([120, 90])
    expect(page).to have_css('article.post .images.multi img', count: 2)
  end

  it 'accumulates files from successive drops' do
    zone.drop(jpg)
    expect(page).to have_css('.status', text: '1 uploaded')
    zone.drop(png)
    expect(page).to have_css('.status', text: '2 uploaded')
    expect(image_ids.size).to eq(2)
  end

  it 'counts rejected files as failed without attaching them' do
    zone.drop(jpg, txt)

    expect(page).to have_css('.status', text: '1 uploaded')
    expect(page).to have_css('.status', text: '1 failed')
    expect(image_ids.size).to eq(1)
  end

  it 'still accepts files chosen through the file input' do
    attach_file 'post_images', png, make_visible: true

    expect(page).to have_css('.status', text: '1 uploaded')
    expect(image_ids.size).to eq(1)
  end
end
