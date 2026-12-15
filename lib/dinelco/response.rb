# frozen_string_literal: true

module Dinelco
  # Respuesta de Dinelco. `body` es el JSON tal cual llega.
  class Response
    attr_reader :http_status, :body

    def initialize(http_status, body)
      @http_status = http_status
      @body = body.is_a?(Hash) ? body : { "data" => body }
    end

    def success?
      http_status.between?(200, 299)
    end

    def [](key)
      body[key.to_s]
    end

    def error_code
      body["errorCode"]
    end

    def error_message
      message = Array(body["message"]).join(", ")
      text = [error_code, message].reject { |part| part.to_s.empty? }.join(": ")
      text.empty? ? "Dinelco respondió HTTP #{http_status}" : text
    end

    def to_h
      body
    end
  end
end
