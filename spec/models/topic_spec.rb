require 'rails_helper'

RSpec.describe Topic, type: :model do
  subject { FactoryBot.create(:topic) }

  it 'sets bumped_at on create' do
    expect(subject.bumped_at).to be_within(5.seconds).of(Time.now)
  end

  it 'turns a blank title into nil' do
    expect(FactoryBot.create(:topic, title: '').title).to be_nil
  end

  describe '#bump' do
    it 'moves bumped_at forward' do
      subject.update_column(:bumped_at, 1.day.ago)
      subject.bump
      expect(subject.reload.bumped_at).to be_within(5.seconds).of(Time.now)
    end
  end

  describe '#increment_pos' do
    it 'increments max_pos' do
      expect { subject.increment_pos }.to change { subject.reload.max_pos }.by(1)
    end
  end

  it 'destroys its posts with it' do
    Post.create!(topic: subject, content: 'hi')
    expect { subject.destroy }.to change { Post.count }.by(-1)
  end
end
