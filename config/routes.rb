# frozen_string_literal: true

Dinelco::Engine.routes.draw do
  resources :notifications, only: :create
end
