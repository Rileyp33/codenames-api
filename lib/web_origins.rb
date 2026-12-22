# Lets the web app's own address call the JSON API from a browser. The mobile
# app sends no Origin header and is unaffected.
# WEB_ORIGINS is a comma-separated list, e.g. "https://example.herokuapp.com".
class WebOrigins
  def initialize(app, allowed = ENV.fetch("WEB_ORIGINS", ""))
    @app = app
    @allowed = allowed.split(",").map(&:strip)
  end

  def call(env)
    origin = env["HTTP_ORIGIN"]
    return @app.call(env) unless @allowed.include?(origin) && env["PATH_INFO"].start_with?("/api/")

    if env["REQUEST_METHOD"] == "OPTIONS"
      return [204, headers(origin).merge("access-control-allow-methods" => "GET, POST",
                                         "access-control-allow-headers" => "content-type",
                                         "access-control-max-age" => "7200"), []]
    end

    status, response_headers, body = @app.call(env)
    [status, response_headers.merge(headers(origin)), body]
  end

  private

  def headers(origin)
    { "access-control-allow-origin" => origin, "vary" => "origin" }
  end
end
