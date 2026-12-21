class TimerChannel < ApplicationCable::Channel
  def subscribed
    @game = authorized_game(params[:timer_id])
    return reject unless @game

    stream_from "timer_#{@game.id}"
  end

  def receive(data)
    return unless @game

    message = data.slice("timer", "resetId").transform_values { |value| value.to_s.first(50) }
    ActionCable.server.broadcast("timer_#{@game.id}", message) if message.any?
  end
end
