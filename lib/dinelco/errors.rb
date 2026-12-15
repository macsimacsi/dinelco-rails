# frozen_string_literal: true

module Dinelco
  class Error < StandardError; end

  # Falta un dato de configuración.
  class ConfigurationError < Error; end

  # No se pudo hablar con Dinelco (timeout, DNS, TLS).
  class ConnectionError < Error; end

  # Dinelco respondió con un HTTP de error.
  class ApiError < Error
    attr_reader :response

    def initialize(response)
      @response = response
      super(response.error_message)
    end

    # Por ejemplo "APPROVED_PAYMENT_NOT_FOUND_FOR_REVERSAL".
    def code
      response.error_code
    end

    def http_status
      response.http_status
    end

    def not_found?
      http_status == 404
    end

    # 401/403: clave inválida o sin el permiso necesario (payment:reversal, payment:create).
    def unauthorized?
      [401, 403].include?(http_status)
    end
  end
end
