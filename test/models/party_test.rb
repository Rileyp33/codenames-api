require "test_helper"

class PartyTest < ActiveSupport::TestCase
  setup { @game = Game.deal!("tiger") }

  def win(game, team) = flip_all(game, "#{team}-agent")
  def nine(game) = game.cells.where(color: "red-agent").count == 9 ? "red" : "blue"

  test "9 agents alternate between teams" do
    games = [@game]
    4.times do
      win(games.last, "red")
      games << games.last.next!
    end
    games.each_cons(2) { |a, b| assert_not_equal nine(a), nine(b) }
    assert_equal ["tiger"], games.map(&:codename).uniq
  end

  test "a win counts once" do
    win(@game, "blue")
    @game.flip!(@game.cells.find_by(color: "civilian").id)
    assert_equal [0, 1], @game.party.reload.values_at(:red_wins, :blue_wins)
  end

  test "hitting the assassin gives the other team the win, first answer only" do
    @game.assassin_hit_by!("red")
    assert_nil @game.assassin_team, "ignored before the assassin is hit"
    flip_all(@game, "assassin")
    assert_equal [0, 0], @game.party.reload.values_at(:red_wins, :blue_wins)
    @game.assassin_hit_by!("purple")
    @game.assassin_hit_by!("red")
    @game.assassin_hit_by!("blue")
    assert_equal [0, 1], @game.party.reload.values_at(:red_wins, :blue_wins)
  end

  test "five wins takes the cup and the next game starts a new race" do
    @game.party.update!(red_wins: 4, blue_wins: 3)
    win(@game, "red")
    assert_equal [5, 3, 1, 0], @game.party.reload.values_at(:red_wins, :blue_wins, :red_cups, :blue_cups)
    @game.next!
    assert_equal [0, 0, 1, 0], @game.party.reload.values_at(:red_wins, :blue_wins, :red_cups, :blue_cups)
  end

  test "an old game leads straight to the party's latest" do
    win(@game, "red")
    second = @game.next!
    win(second, "blue")
    third = second.next!
    assert_equal third.id, @game.next_game_id
    assert_equal third, @game.next!
  end

  test "a game from before parties can still move on" do
    @game.update!(party: nil)
    win(@game, "red")
    assert_nil @game.state[:party]
    following = @game.next!
    assert_not_nil following.party_id
    assert_equal following.party_id, @game.reload.party_id
  end
end
