class Game < ApplicationRecord
  BOARD_SIZE = 25

  class NotFinished < StandardError; end

  belongs_to :party, optional: true # games from before parties have none
  has_many :cells, -> { order(:position) }, dependent: :delete_all

  validates :codename, presence: true, length: { maximum: 50 }

  # Deals a board of 25 random words: 9 and 8 agents, 7 civilians and
  # 1 assassin. Without a party this starts a new one, and a random team gets 9.
  def self.deal!(codename, party: nil, nine: Party::TEAMS.sample)
    transaction do
      game = create!(codename:, party: party || Party.new)
      words = Word.order(Arel.sql("RANDOM()")).limit(BOARD_SIZE).ids
      raise "Not enough words, run db:seed" if words.size < BOARD_SIZE

      red, blue = nine == "red" ? [9, 8] : [8, 9]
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
      party&.record_win!(winner) if winner
    end
  end

  # Nobody's turn is tracked, so a player says who hit the assassin. The first
  # answer counts, and the other team gets the win.
  def assassin_hit_by!(team)
    with_lock do
      next unless Party::TEAMS.include?(team) && assassin_hit? && assassin_team.nil? && next_game_id.nil?

      update!(assassin_team: team)
      party&.record_win!(winner)
    end
  end

  # Moves the party on. Everyone who asks gets the same new game, and 9 agents
  # alternate between the teams.
  def next!
    raise NotFinished if result.blank?

    update!(party: Party.create!) unless party
    party.with_lock do
      latest = party.games.order(:id).last
      next latest if latest != self

      party.start_new_cup_if_won!
      nine = cells.where(color: "red-agent").count == 9 ? "blue" : "red"
      self.class.deal!(codename, party:, nine:)
    end
  end

  # The party's current game, when it is no longer this one.
  def next_game_id
    return unless party_id

    latest = Game.where(party_id:).maximum(:id)
    latest if latest != id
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
      result:,
      assassin_team:,
      next_game_id:,
      party: party&.reload&.as_payload
    }
  end

  private

  def assassin_hit? = result.to_s.start_with?("Assassin")

  def winner
    case result
    when "Red team wins!" then "red"
    when "Blue team wins!" then "blue"
    else { "red" => "blue", "blue" => "red" }[assassin_team]
    end
  end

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
