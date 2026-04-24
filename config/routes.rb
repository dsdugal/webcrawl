# frozen_string_literal: true

Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      post "snapshots", to: "snapshots#create"
      get "snapshots/read", to: "snapshots#read"
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
