Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "animes#index"

  resources :animes, only: [ :index, :show ] do
    member { get :torrents }
    collection { get "from_bangumi/:bangumi_id", action: :from_bangumi, as: :from_bangumi }
  end
  get "search", to: "search#index"
  resources :subscriptions, only: [ :index, :create, :update, :destroy ]
  resources :notifications, only: [ :index ] do
    collection do
      patch :mark_all_read
    end
    member do
      patch :mark_read
    end
  end
end
