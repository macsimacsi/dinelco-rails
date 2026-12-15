# frozen_string_literal: true

require "dinelco/version"
require "dinelco/errors"
require "dinelco/configuration"
require "dinelco/http"
require "dinelco/response"
require "dinelco/session"
require "dinelco/client"
require "dinelco/notification"
require "dinelco/engine" if defined?(Rails::Engine)

# Integración con Dinelco Checkout (red Bepsa).
module Dinelco
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield configuration
    end

    def reset_configuration!
      @configuration = Configuration.new
    end

    def client
      Client.new
    end
  end
end
