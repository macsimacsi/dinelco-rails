# frozen_string_literal: true

module Dinelco
  # Aviso que Dinelco envía a callbackUrl (o a la URL por defecto del comercio).
  #
  # IMPORTANTE: el aviso no tiene firma ni reintentos. No lo uses para decidir si un pedido
  # está pagado: usalo para disparar una consulta (Dinelco.client.session_by_reference) y,
  # aparte, consultá periódicamente los pagos pendientes.
  class Notification
    attr_reader :body

    def initialize(payload)
      payload = payload.to_unsafe_h if payload.respond_to?(:to_unsafe_h)
      @body = payload.to_h.transform_keys(&:to_s)
    end

    # Por ejemplo "payment.reversal.approved". Los avisos de pago no siempre lo traen.
    def event
      body["event"]
    end

    def data
      (body["data"] || {}).to_h.transform_keys(&:to_s)
    end

    # La referencia viene arriba en los avisos de pago y dentro de "data" en los de reversa.
    def client_reference_id
      body["clientReferenceId"] || data["clientReferenceId"]
    end

    def session_id
      body["sessionId"] || data["sessionId"]
    end

    def reversal?
      event.to_s.start_with?("payment.reversal")
    end

    # Datos del catastro de tarjeta (status SUCCESSFUL/FAILED y paymentMethodInfo con tokenId).
    def registry_info
      (body["registryInfo"] || data["registryInfo"] || {}).to_h.transform_keys(&:to_s)
    end

    def registry?
      !registry_info.empty?
    end

    def to_h
      body
    end
  end
end
