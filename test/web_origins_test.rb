require "test_helper"

class WebOriginsTest < ActiveSupport::TestCase
  SITE = "https://web.example"

  setup do
    inner = ->(_env) { [200, { "content-type" => "application/json" }, ["{}"]] }
    @app = WebOrigins.new(inner, "#{SITE}, https://other.example")
  end

  def request(origin:, method: "GET", path: "/api/v1/local_games")
    @app.call("HTTP_ORIGIN" => origin, "REQUEST_METHOD" => method, "PATH_INFO" => path)
  end

  test "the web app may read responses and send JSON" do
    assert_equal SITE, request(origin: SITE)[1]["access-control-allow-origin"]
    status, headers, = request(origin: SITE, method: "OPTIONS")
    assert_equal 204, status
    assert_equal "content-type", headers["access-control-allow-headers"]
  end

  test "other sites and the mobile app get no extra headers" do
    assert_nil request(origin: "https://evil.example")[1]["access-control-allow-origin"]
    assert_nil request(origin: nil)[1]["access-control-allow-origin"]
  end
end
