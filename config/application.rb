require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_cable/engine"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

require_relative "../lib/web_origins"

module CodenamesApi
  class Application < Rails::Application
    config.load_defaults 8.1
    config.api_only = true
    config.middleware.insert_before 0, WebOrigins

    # The mobile client sends no browser Origin. Access is controlled by the
    # game codename, which every channel subscription must provide.
    config.action_cable.disable_request_forgery_protection = true
  end
end
