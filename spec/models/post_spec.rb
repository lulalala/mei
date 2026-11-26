require 'rails_helper'

RSpec.describe Post, type: :model do
  before do
    allow(subject).to receive(:board) { FactoryBot.create(:board) }
  end
  describe '#options_raw=' do
    it 'analyze value' do
      subject.options_raw = 'sage sg-epk@jtk93.x29.jp'
      subject.options.should include 'sage'
      subject.email.should include 'sg-epk@jtk93.x29.jp'
    end

    it 'can handle empty string' do
      subject.options_raw = ''
      expect(subject.options.empty?).to eq(true)
    end
  end

  describe 'reply' do
    let!(:board) { FactoryBot.create(:board) }
    let!(:topic) { FactoryBot.create(:topic, board:board)}
    let!(:post1) { FactoryBot.create(:post, topic:topic, content:'first post')}

    it do
      post2 = Post.create(topic: topic, content: "> 1 foo")
      post3 = Post.create(topic: topic, content: "> 1\n > 2 bar")

      expect(post2.parents).to contain_exactly(post1)
      expect(post3.parents).to contain_exactly(post1, post2)

      expect(post1.children).to contain_exactly(post2, post3)
      expect(post2.children).to contain_exactly(post3)
    end

    describe '#turn_reply_to_link' do
      it "convert reference to link" do
        post2 = Post.create(topic: topic, content: "> 1 foo")

        expect(post2.content_html).to include(%{<a href="/#{board.seo_name}/topics/#{topic.id}##{post1.presenter.dom_id}">&gt; 1</a> foo})

        # test for position over 10
        topic.update_column(:max_pos, 42)
        post2.update_column(:pos, 42)

        post3 = Post.create(topic: topic, content: "> 42 foo")

        expect(post3.content_html).to include(%{<a href="/#{board.seo_name}/topics/#{topic.id}##{post2.presenter.dom_id}">&gt; 42</a> foo})
      end
    end
  end

  describe 'locked topic' do
    let!(:topic) { FactoryBot.create(:topic, locked:true)}
    subject { FactoryBot.build(:post, topic: topic) }

    it 'can not reply to locked topic' do
      expect(subject.save).to eq(false)
      expect(subject.errors.added?(:topic, :locked)).to eq(true)
    end
  end

  describe 'persistence' do
    let(:topic) { FactoryBot.create(:topic) }

    it 'round-trips options as an array' do
      post = Post.create!(topic: topic, content: 'hi', options_raw: 'sage')
      expect(post.reload.options).to eq(['sage'])
    end

    it 'requires content or an image' do
      post = Post.new(topic: topic, content: '')
      expect(post.save).to eq(false)
      expect(post.errors.added?(:base, :no_content)).to eq(true)
    end

    it 'assigns increasing positions and bumps the topic' do
      first = Post.create!(topic: topic, content: 'a')
      second = Post.create!(topic: topic, content: 'b')
      expect([first.pos, second.pos]).to eq([1, 2])
      expect(topic.reload.max_pos).to eq(2)
    end

    it 'escapes html in content' do
      post = Post.create!(topic: topic, content: '<script>x</script>')
      expect(post.content_html).not_to include('<script>')
    end

    it 'wraps paragraphs, turns single newlines into <br /> and keeps the quote tag' do
      post = Post.new(content: "one\ntwo\n\n> three")
      expect(post.content_html).to eq("<p>one\n<br />two</p>\n\n<p><quote>&gt; three</quote>\n</p>")
    end

    it 'renders no html for whitespace-only content' do
      expect(Post.new(content: "  \n ").content_html).to eq('')
    end
  end
end
