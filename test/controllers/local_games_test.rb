require "test_helper"

class LocalGamesTest < ActionDispatch::IntegrationTest
  test "create then join" do
    post "/api/v1/local_games", params: { codename: "tiger", role: "operative" }, as: :json
    assert_response :success
    id = response.parsed_body["game_id"]

    get "/api/v1/local_games/#{id}", params: { codename: "tiger" }
    body = response.parsed_body
    assert_equal %w[assassin blue_score blue_total cells codename game_id red_score red_total result], body.keys.sort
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
end
