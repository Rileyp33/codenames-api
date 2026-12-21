class Api::V1::LocalGamesController < ApplicationController
  rate_limit to: 30, within: 1.minute, only: :create

  rescue_from ActiveRecord::RecordNotFound do
    render json: { error: "Game not found" }, status: :not_found
  end

  rescue_from ActiveRecord::RecordInvalid do |error|
    render json: { error: error.message }, status: :unprocessable_content
  end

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
end
