require "test_helper"

class LocalGamesTest < ActionDispatch::IntegrationTest
  include ActionCable::TestHelper

  test "create then join" do
    post "/api/v1/local_games", params: { codename: "tiger", role: "operative" }, as: :json
    assert_response :success
    id = response.parsed_body["game_id"]

    get "/api/v1/local_games/#{id}", params: { codename: "tiger" }
    body = response.parsed_body
    assert_equal %w[assassin assassin_team blue_score blue_total cells codename game_id next_game_id party red_score red_total result], body.keys.sort
    assert_equal %w[cell_id color flipped_status position word], body["cells"].first.keys.sort
    assert_equal 25, body["cells"].size
  end

  test "wrong codename returns an error without the board" do
    game = Game.deal!("tiger")
    get "/api/v1/local_games/#{game.id}", params: { codename: "nope" }
    assert_response :success
    assert_equal ["error"], response.parsed_body.keys
  end

  test "missing game is a 404 and blank codename a 422" do
    get "/api/v1/local_games/0", params: { codename: "x" }
    assert_response :not_found
    post "/api/v1/local_games", params: { codename: " " }, as: :json
    assert_response :unprocessable_content
  end

  test "next game moves the party once and tells everyone" do
    game = Game.deal!("tiger")
    post "/api/v1/local_games/#{game.id}/next_game", params: { codename: "tiger" }, as: :json
    assert_response :conflict

    flip_all(game, "red-agent")
    ids = 2.times.map do
      post "/api/v1/local_games/#{game.id}/next_game", params: { codename: "tiger" }, as: :json
      response.parsed_body["game_id"]
    end
    assert_equal 1, ids.uniq.size
    assert_broadcasts "party_#{game.party_id}", 2

    get "/api/v1/local_games/#{game.id}", params: { codename: "tiger" }
    assert_equal ids.first, response.parsed_body["next_game_id"]
    get "/api/v1/local_games/#{ids.first}", params: { codename: "tiger" }
    assert_nil response.parsed_body["next_game_id"]
    assert_equal 1, response.parsed_body["party"]["red_wins"]
  end

  test "assassin answer and score reset are broadcast" do
    game = Game.deal!("tiger")
    flip_all(game, "assassin")
    post "/api/v1/local_games/#{game.id}/assassin_team", params: { codename: "tiger", team: "red" }, as: :json
    assert_equal 1, response.parsed_body["party"]["blue_wins"]
    assert_broadcasts "game_#{game.id}", 1

    post "/api/v1/local_games/#{game.id}/reset_score", params: { codename: "tiger" }, as: :json
    assert_equal 0, response.parsed_body["party"]["blue_wins"]
    assert_broadcasts "party_#{game.party_id}", 1
  end

  test "party actions need the codename" do
    game = Game.deal!("tiger")
    %w[next_game assassin_team reset_score].each do |action|
      post "/api/v1/local_games/#{game.id}/#{action}", params: { codename: "nope" }, as: :json
      assert_response :not_found
    end
  end
end
