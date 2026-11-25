class Board < ApplicationRecord
  has_many :topics, inverse_of: :board

  serialize :config, coder: BoardConfigSerializer
  def config
    @cascaded_config ||= begin
      global_config = Setting.dig_and_wrap(:board)
      board_config = super
      # Settei::Base#merge returns a new object instead of mutating.
      board_config ? global_config.merge(board_config) : global_config
    end
  end

  def to_param
    seo_name
  end

  # Reply Omittion

  def reply_omit_condition
    Setting.dig(:board, :reply_omit_condition)
  end

  # @return total file size in bytes
  def file_size
    file_size = 0

    Image.joins(:post => :topic).where(:post => {:topic => {:board => self}}).find_each do |i|
      file_size += i.file_size
    end

    file_size
  end
end
