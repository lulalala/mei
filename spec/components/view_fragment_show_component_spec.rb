require 'rails_helper'
require 'view_component/test_helpers'

RSpec.describe ViewFragment::ShowComponent, type: :component do
  include ViewComponent::TestHelpers

  let(:board) { FactoryBot.create(:board) }

  it 'renders the stored html unescaped' do
    ViewFragment.create!(board: board, name: 'after_form', content: '<p class="note">hi</p>')
    render_inline(described_class.new(board: board, name: 'after_form'))
    expect(page).to have_css('p.note', text: 'hi')
  end

  it 'renders nothing when there is no fragment with that name' do
    render_inline(described_class.new(board: board, name: 'missing'))
    expect(rendered_content).to be_blank
  end

  it 'does not use another board\'s fragment' do
    ViewFragment.create!(board: FactoryBot.create(:board), name: 'after_form', content: 'other')
    render_inline(described_class.new(board: board, name: 'after_form'))
    expect(rendered_content).to be_blank
  end
end
