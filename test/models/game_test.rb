require "test_helper"

class GameTest < ActiveSupport::TestCase
  setup { @game = Game.deal!("tiger") }

  test "deals a legal board" do
    colors = @game.cells.pluck(:color).tally
    assert_equal 1, colors["assassin"]
    assert_equal 7, colors["civilian"]
    assert_equal [8, 9], colors.values_at("red-agent", "blue-agent").sort
    assert_equal (0..24).to_a, @game.cells.pluck(:position)
    assert_equal 25, @game.cells.distinct.reorder(nil).count(:word_id)
  end

  test "each team can win" do
    flip_all(@game, "red-agent")
    assert_equal "Red team wins!", @game.result

    other = Game.deal!("lion")
    flip_all(other, "blue-agent")
    assert_equal "Blue team wins!", other.result
  end

  test "assassin ends the game and locks the board" do
    flip_all(@game, "assassin")
    assert_equal "Assassin contacted. Game over.", @game.result

    @game.flip!(@game.cells.find_by(color: "civilian").id)
    assert_equal 1, @game.cells.where(flipped_status: "up").count
  end

  test "cannot flip another game's card" do
    other = Game.deal!("lion")
    @game.flip!(other.cells.first.id)
    assert_equal 0, Cell.where(flipped_status: "up").count
  end

  test "live update fits in a Postgres notification" do
    # NOTIFY payloads must stay under 8000 bytes, and the JSON is encoded twice.
    assert_operator @game.state.to_json.to_json.bytesize, :<, 7000
  end
end
