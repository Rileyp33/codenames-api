require "test_helper"

class GameChannelTest < ActionCable::Channel::TestCase
  tests GameChannel

  setup { @game = Game.deal!("tiger") }

  test "rejects a wrong or missing codename" do
    subscribe game_id: @game.id, codename: "nope"
    assert subscription.rejected?
    subscribe game_id: @game.id
    assert subscription.rejected?
  end

  test "a flip is broadcast to the game" do
    subscribe game_id: @game.id, codename: "tiger"
    assert_has_stream "game_#{@game.id}"
    assert_has_stream "party_#{@game.party_id}"
    cell = @game.cells.find_by(color: "civilian")
    assert_broadcasts("game_#{@game.id}", 1) { perform :receive, cell_id: cell.id }
    assert_equal "up", cell.reload.flipped_status
  end
end
