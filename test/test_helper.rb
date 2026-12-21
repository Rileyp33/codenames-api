ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

class ActiveSupport::TestCase
  setup { Rails.application.load_seed }

  def flip_all(game, color)
    game.cells.where(color:).ids.each { |id| game.flip!(id) }
  end
end
