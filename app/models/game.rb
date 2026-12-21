class Game < ApplicationRecord
  BOARD_SIZE = 25

  has_many :cells, -> { order(:position) }, dependent: :delete_all

  validates :codename, presence: true, length: { maximum: 50 }

  # Deals a board of 25 random words: 9 and 8 agents (random team gets 9),
  # 7 civilians and 1 assassin.
  def self.deal!(codename)
    transaction do
      game = create!(codename:)
      words = Word.order(Arel.sql("RANDOM()")).limit(BOARD_SIZE).ids
      raise "Not enough words, run db:seed" if words.size < BOARD_SIZE

      red, blue = [8, 9].shuffle
      colors = (["assassin"] + ["civilian"] * 7 + ["red-agent"] * red + ["blue-agent"] * blue).shuffle
      Cell.insert_all!(
        words.zip(colors).each_with_index.map do |(word_id, color), position|
          { game_id: game.id, word_id:, color:, position:, flipped_status: "down" }
        end
      )
      game
    end
  end

  # The row lock keeps two simultaneous taps from scoring against stale data.
  def flip!(cell_id)
    with_lock do
      next if result.present?

      cell = cells.find_by(id: cell_id)
      next unless cell

      cell.update!(flipped_status: "up")
      update!(result: outcome)
    end
  end

  def state
    board = cells.includes(:word).to_a
    {
      cells: board.map(&:as_payload),
      red_score: count(board, "red-agent", up: true),
      red_total: count(board, "red-agent"),
      blue_score: count(board, "blue-agent", up: true),
      blue_total: count(board, "blue-agent"),
      assassin: count(board, "assassin", up: true),
      result:
    }
  end

  private

  def outcome
    down = cells.reorder(nil).where(flipped_status: "down").group(:color).count
    if !down.key?("red-agent") then "Red team wins!"
    elsif !down.key?("blue-agent") then "Blue team wins!"
    elsif !down.key?("assassin") then "Assassin contacted. Game over."
    end
  end

  def count(board, color, up: false)
    board.count { |cell| cell.color == color && (!up || cell.flipped_status == "up") }
  end
end
