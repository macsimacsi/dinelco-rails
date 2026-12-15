# frozen_string_literal: true

require "bigdecimal"
require "erb"

module Dinelco
  # Cliente de Dinelco Checkout. Autentica con `Authorization: Bearer di_sk_...`.
  #
  #   checkout = Dinelco.client.create_session(
  #     client_reference_id: "PED-#{order.id}-#{attempt}", amount: order.total,
  #     target_origin: "https://tienda.com.py", return_url: order_url(order),
  #     callback_url: "https://tienda.com.py/dinelco/notifications"
  #   )
  #   checkout["integrityToken"] # dura ~10 minutos; va al formulario del iframe
  class Client
    attr_reader :config

    def initialize(config = Dinelco.configuration, **overrides)
      @config = config.dup
      overrides.each { |k, v| @config.public_send("#{k}=", v) }
      @config.require!(:secret_key)
    end

    # POST /v1/checkout-session -> { integrityToken, expirationDate, sessionId }
    def create_session(client_reference_id:, amount:, target_origin:, currency: "PYG", callback_url: nil,
                       return_url: nil, line_items: nil, metadata: nil, customer: nil)
      body = { clientReferenceId: client_reference_id, amount: integer_amount(amount), currency: currency,
               targetOrigin: target_origin, callbackUrl: callback_url, returnUrl: return_url,
               lineItems: line_items, metadata: metadata, customer: customer }.compact
      request(:post, "checkout-session", body)
    end

    # GET /v1/checkout-session/{sessionId}
    def session(session_id)
      Session.new(request(:get, "checkout-session/#{escape(session_id)}").body)
    end

    # GET /v1/checkout-session?clientReferenceId=...
    def session_by_reference(client_reference_id)
      Session.new(request(:get, "checkout-session?clientReferenceId=#{escape(client_reference_id)}").body)
    end

    # POST /v1/payment/reversal. Reversa total, dentro de las 24 h. Requiere el permiso payment:reversal.
    def reverse(operation_number:, client_reference_id: nil)
      body = { operationNumber: operation_number.to_s, clientReferenceId: client_reference_id }.compact
      request(:post, "payment/reversal", body)
    end

    # POST /v1/checkout-session/registry: catastro de tarjeta embebido (no cobra).
    # El tokenId de la tarjeta llega solo en el aviso (callback_url), no en la consulta.
    def create_registry_session(client_reference_id:, target_origin:, callback_url: nil, return_url: nil,
                                customer: nil)
      body = { clientReferenceId: client_reference_id, amount: 0, currency: "PYG", targetOrigin: target_origin,
               callbackUrl: callback_url, returnUrl: return_url, customer: customer }.compact
      request(:post, "checkout-session/registry", body)
    end

    # POST /v3/payment: cobro con tarjeta catastrada. Requiere el permiso payment:create.
    # Antes de reintentar un cobro sin respuesta, consultá con #token_payment para no cobrar dos veces.
    def pay_with_token(client_reference_id:, amount:, token_id:, currency: "PYG", metadata: nil, customer: nil)
      body = { clientReferenceId: client_reference_id, amount: integer_amount(amount), currency: currency,
               paymentMethod: { tokenId: token_id }, paymentOptions: {}, metadata: metadata,
               customer: customer }.compact
      Session.from_token_payment(request(:post, "payment", body, version: 3).body)
    end

    # GET /v3/payment/{clientReferenceId}
    def token_payment(client_reference_id)
      Session.from_token_payment(request(:get, "payment/#{escape(client_reference_id)}", version: 3).body)
    end

    private

    # Dinelco cobra en guaraníes enteros.
    def integer_amount(value)
      BigDecimal(value.to_s).round.to_i
    end

    def escape(value)
      ERB::Util.url_encode(value.to_s)
    end

    def request(method, path, body = nil, version: 1)
      response = http(version).request(method, path, body)
      raise ApiError, response unless response.success?

      response
    end

    def http(version)
      @http ||= {}
      @http[version] ||= HTTP.new(config.api_url(version), config,
                                  headers: { "Authorization" => "Bearer #{config.secret_key}" })
    end
  end
end
