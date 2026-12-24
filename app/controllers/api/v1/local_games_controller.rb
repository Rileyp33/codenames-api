class Api::V1::LocalGamesController < ApplicationController
  rate_limit to: 30, within: 1.minute, only: [:create, :next_game]

  rescue_from ActiveRecord::RecordNotFound do
    render json: { error: "Game not found" }, status: :not_found
  end

  rescue_from ActiveRecord::RecordInvalid do |error|
    render json: { error: error.message }, status: :unprocessable_content
  end

  rescue_from Game::NotFinished do
    render json: { error: "This game is still going" }, status: :conflict
  end

  before_action :authorize_game, only: [:next_game, :assassin_team, :reset_score]

  def show
    game = Game.find(params[:id])

    if game.codename == params[:codename].to_s
      render json: { game_id: game.id, codename: game.codename, **game.state }
    else
      # The app expects a 200 with an error key here.
      render json: { error: "Invalid codename for Game ID: #{game.id}" }
    end
  end

  def create
    game = Game.deal!(params[:codename].to_s.strip)
    render json: { game_id: game.id, codename: game.codename }
  end

  def next_game
    game = @game.next!
    broadcast_party(next_game_id: game.id) if game.previously_new_record?
    render json: { game_id: game.id, codename: game.codename }
  end

  def assassin_team
    @game.assassin_hit_by!(params[:team])
    ActionCable.server.broadcast("game_#{@game.id}", @game.state)
    render json: @game.state
  end

  def reset_score
    @game.party&.reset_score!
    broadcast_party
    render json: { party: @game.party&.as_payload }
  end

  private

  def authorize_game
    @game = Game.find_by!(id: params[:id], codename: params[:codename].to_s)
  end

  def broadcast_party(extra = {})
    return unless @game.party

    ActionCable.server.broadcast("party_#{@game.party_id}", { party: @game.party.reload.as_payload, **extra })
  end
end
