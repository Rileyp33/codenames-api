module ApplicationCable
  class Channel < ActionCable::Channel::Base
    private

    def authorized_game(id)
      Game.find_by(id:, codename: params[:codename].to_s)
    end
  end
end
