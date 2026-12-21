class Cell < ApplicationRecord
  COLORS = %w[red-agent blue-agent civilian assassin].freeze
  STATUSES = %w[up down].freeze

  belongs_to :game
  belongs_to :word

  validates :color, inclusion: COLORS
  validates :flipped_status, inclusion: STATUSES
  validates :position, presence: true

  def as_payload
    { cell_id: id, word: word.word, color:, position:, flipped_status: }
  end
end
