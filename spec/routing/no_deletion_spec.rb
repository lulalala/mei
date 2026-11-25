require 'rails_helper'

# There is no login, so nothing may let a visitor delete a topic or a post
# (boards are pruned by PruneJob instead). Pins that no such route exists.
RSpec.describe 'deleting over http', type: :routing do
  it 'has no route to delete a topic' do
    expect(delete: '/anyboard/topics/1').not_to be_routable
  end

  it 'has no route to delete a post' do
    expect(delete: '/anyboard/posts/1').not_to be_routable
  end

  it 'has no route to list topics or posts as collections' do
    expect(get: '/anyboard/topics').not_to be_routable
    expect(get: '/anyboard/posts').not_to be_routable
  end
end
