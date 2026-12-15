# frozen_string_literal: true

module Dinelco
  # Montalo en config/routes.rb:  mount Dinelco::Engine => "/dinelco"
  # Expone POST /dinelco/notifications para los avisos.
  class Engine < ::Rails::Engine
    isolate_namespace Dinelco

    initializer "dinelco.checkout_helper" do
      require "dinelco/checkout_helper"
      ActiveSupport.on_load(:action_view) { include Dinelco::CheckoutHelper }
    end
  end
end
