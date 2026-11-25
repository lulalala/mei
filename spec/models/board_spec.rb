require 'rails_helper'

RSpec.describe Board, type: :model do
  describe "#config" do
    it "uses global config as default" do
      Setting.dig('board')['foo'] = 1
      subject.config.dig(:foo).should == 1
    end
    it "uses board config with higher precedence" do
      Setting.dig('board')['foo'] = 1
      subject.config = {'foo' => 2}
     subject.config.dig(:foo).should == 2
    end
    it "does not interfere with other board configs" do
      Setting.dig('board')['foo'] = 1

      board1 = FactoryBot.create(:board, config: {'foo' => 7})
      board2 = FactoryBot.create(:board)

      board2.config.dig(:foo).should == 1

      board3 = FactoryBot.create(:board, config: {'foo' => 9})

      board3.config.dig(:foo).should == 9
      board2.config.dig(:foo).should == 1
      board1.config.dig(:foo).should == 7
    end

    it "persists board config through the serializer" do
      board = FactoryBot.create(:board, config: {'foo' => 7})
      expect(Board.find(board.id).config.dig(:foo)).to eq(7)
      expect(Board.find(board.id).read_attribute(:config)).to eq('foo' => 7)
    end

    it "treats blank config as empty" do
      board = FactoryBot.create(:board, config: '')
      expect(board.reload.read_attribute(:config)).to eq({})
    end

    it "replaces nested keys wholesale (shallow merge)" do
      Setting.dig('board')['pagination'] = {'per_page' => 5, 'max_page' => 9}
      board = FactoryBot.build(:board, config: {'pagination' => {'per_page' => 50}})
      expect(board.config.dig(:pagination, :per_page)).to eq(50)
      expect(board.config.dig(:pagination, :max_page)).to be_nil
    end
  end
end
