Rails.application.routes.draw do
  devise_for :users, controllers: {
    registrations: "users/registrations",
    sessions: "users/sessions"
  }

  devise_scope :user do
    get "users/mfa", to: "users/mfa#show", as: :users_mfa
    post "users/mfa", to: "users/mfa#verify"
    post "users/mfa/recovery", to: "users/mfa#recovery", as: :users_mfa_recovery
  end

  authenticated :user do
    root "dashboard#show", as: :authenticated_root
  end

  unauthenticated do
    root "pages#home"
  end

  get "up" => "rails/health#show", as: :rails_health_check
  get "healthz", to: "health#show"
  get "readyz", to: "health#ready"

  resource :dashboard, only: [ :show ], controller: "dashboard"
  resource :account, only: [ :show, :update ] do
    post :enable_mfa
    post :confirm_mfa
    post :disable_mfa
    post :regenerate_recovery_codes
    post :request_deletion
    post :revoke_sessions
  end

  resources :organizations, only: [ :index, :new, :create, :show ] do
    post :switch, on: :member
    get :suspended, on: :member
    post :transfer_ownership, on: :member
    resources :memberships, only: [ :index, :update, :destroy ]
    resources :invitations, only: [ :index, :create, :destroy ]
    resource :billing, only: [ :show, :update ] do
      post :checkout
      post :portal
      post :cancel
    end
    resources :audit_events, only: [ :index ]
    resources :api_keys, only: [ :index, :create, :destroy ]
  end

  resources :projects do
    resources :tasks
    resources :files, only: [ :show, :destroy ], controller: "project_files"
  end

  resources :notifications, only: [ :index ] do
    post :mark_read, on: :member
    post :mark_all_read, on: :collection
  end

  get "invitations/:token/accept", to: "invitation_acceptances#show", as: :accept_invitation
  post "invitations/:token/accept", to: "invitation_acceptances#create"

  namespace :api do
    namespace :v1 do
      resources :projects do
        resources :tasks
      end
      resource :me, only: [ :show ], controller: "me"
    end
  end

  post "webhooks/billing/:provider", to: "webhooks/billing#receive", as: :billing_webhook

  namespace :admin do
    root "dashboard#show"
    resources :organizations, only: [ :index, :show, :update ] do
      post :suspend, on: :member
      post :reactivate, on: :member
    end
    resources :users, only: [ :index, :show ]
    resources :jobs, only: [ :index ]
    resources :audit_events, only: [ :index ]
  end

  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
end
