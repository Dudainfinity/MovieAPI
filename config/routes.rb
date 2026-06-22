Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      get "movies/search",  to: "movies#search"
      get "movies/popular", to: "movies#popular"
      get "movies/:id",     to: "movies#show", constraints: { id: /\d+/ }
    end
  end

  # Raiz: pequeno descritor da API (em vez de uma tela).
  root to: "info#index"
end
