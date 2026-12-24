class GameChannel < ApplicationCable::Channel
  def subscribed
    @game = authorized_game(params[:game_id])
    return reject unless @game

    stream_from "game_#{@game.id}"
    # Score resets and the move to the next game reach everyone in the party.
    stream_from "party_#{@game.party_id}" if @game.party_id
  end

  def receive(data)
    return unless @game

    @game.flip!(data["cell_id"])
    ActionCable.server.broadcast("game_#{@game.id}", @game.state)
  end
end
