# frozen_string_literal: true

module Dinelco
  # Estado de una sesión de checkout (GET /checkout-session) o de un pago con token (GET /v3/payment).
  #
  #   session = Dinelco.client.session_by_reference("PED-42-1")
  #   session.paid?(amount: 150_000) # APPROVED + PYG + monto exacto + misma referencia
  class Session
    PAYMENT_STATUSES = %w[PROCESSING APPROVED REJECTED VOIDED].freeze

    attr_reader :body

    def initialize(body)
      @body = body.to_h.transform_keys(&:to_s)
    end

    # El pago con token (v3) responde plano; se lleva a la forma de una sesión.
    def self.from_token_payment(body)
      body = body.to_h.transform_keys(&:to_s)
      new("clientReferenceId" => body["clientReferenceId"], "payment" => body)
    end

    def session_id
      body["sessionId"]
    end

    def client_reference_id
      body["clientReferenceId"]
    end

    # REQUIRES_PAYMENT o SUCCESS.
    def session_status
      body["sessionStatus"]
    end

    def payment
      (body["payment"] || {}).to_h.transform_keys(&:to_s)
    end

    # PROCESSING, APPROVED, REJECTED, VOIDED o nil si todavía no hay pago.
    def payment_status
      status = payment["status"].to_s.upcase
      status.empty? ? nil : status
    end

    def operation_number
      payment["operationNumber"]&.to_s
    end

    def authorization_code
      payment["authorizationCode"]
    end

    def amount
      payment["amount"]
    end

    def currency
      payment["currency"]
    end

    PAYMENT_STATUSES.each do |status|
      define_method(:"#{status.downcase}?") { payment_status == status }
    end

    def pending?
      payment_status.nil? || processing?
    end

    # Solo da true si el pago está aprobado y coincide con lo que esperás cobrar.
    def paid?(amount:, reference: nil, currency: "PYG")
      approved? && !operation_number.to_s.empty? &&
        self.currency.to_s.upcase == currency &&
        self.amount.to_f.round == amount.to_f.round &&
        (reference.nil? || client_reference_id.to_s == reference.to_s)
    end

    def to_h
      body
    end
  end
end
