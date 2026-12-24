Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resources :local_games, only: [:show, :create] do
        member do
          post :next_game
          post :assassin_team
          post :reset_score
        end
      end
    end
  end
end
