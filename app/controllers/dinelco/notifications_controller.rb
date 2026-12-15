# frozen_string_literal: true

module Dinelco
  # Recibe los avisos de Dinelco. Como no vienen firmados, solo se acepta el origen
  # (IPs de Dinelco) y se publica "notification.dinelco" para que la app consulte el estado real.
  # Responde siempre 200 con el mismo cuerpo, para no revelar qué referencias existen.
  class NotificationsController < ActionController::API
    def create
      unless Dinelco.configuration.notification_ip_allowed?(request.remote_ip)
        Dinelco.configuration.logger&.warn("[dinelco] aviso rechazado desde #{request.remote_ip}")
        return head :forbidden
      end

      notification = Dinelco::Notification.new(payload)
      ActiveSupport::Notifications.instrument("notification.dinelco", notification: notification) do
        Dinelco.configuration.on_notification&.call(notification)
      end

      render json: { received: true }
    end

    private

    def payload
      JSON.parse(request.raw_post)
    rescue JSON::ParserError
      {}
    end
  end
end
