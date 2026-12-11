require 'rails_helper'

# Without JavaScript, blueimp never takes over the file input, so the files
# chosen in it (multiple: true, since bb32ffb) go up with the post form in one
# request as post[images][], and PostForm#build_images_from_params saves them.
RSpec.describe 'Uploading images without JavaScript', type: :feature do
  let(:board) { FactoryBot.create(:board) }
  let(:files) { Rails.root.join('spec/fixtures/files') }
  let(:jpg) { files.join('sample.jpg').to_s }
  let(:png) { files.join('sample2.png').to_s }

  after { Image.find_each(&:remove_image!) }

  it 'saves several files chosen at once with the post' do
    visit "/#{board.seo_name}"

    fill_in 'post_title', with: 'no js'
    fill_in 'post_content', with: 'with pictures'
    attach_file 'post_images', [jpg, png]
    click_button 'Create Post'

    expect(Post.last.images.map(&:width)).to match_array([120, 90])
    expect(page).to have_current_path(%r{/topics/})
    expect(page).to have_css('article.post .images.multi img', count: 2)
  end
end
