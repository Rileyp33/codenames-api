# A group playing game after game with one codename, and its running score.
# The first team to CUP_TARGET wins takes the cup, and the next game starts
# a new race.
class Party < ApplicationRecord
  CUP_TARGET = 5
  TEAMS = %w[red blue].freeze

  has_many :games

  def record_win!(team)
    with_lock do
      wins = self["#{team}_wins"] + 1
      update!("#{team}_wins" => wins)
      update!("#{team}_cups" => self["#{team}_cups"] + 1) if wins == CUP_TARGET
    end
  end

  def start_new_cup_if_won!
    update!(red_wins: 0, blue_wins: 0) if [red_wins, blue_wins].max >= CUP_TARGET
  end

  def reset_score!
    update!(red_wins: 0, blue_wins: 0, red_cups: 0, blue_cups: 0)
  end

  def as_payload
    { red_wins:, blue_wins:, red_cups:, blue_cups:, target: CUP_TARGET }
  end
end
