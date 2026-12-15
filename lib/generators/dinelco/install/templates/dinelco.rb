# frozen_string_literal: true

Dinelco.configure do |config|
  dinelco = Rails.application.credentials.dinelco || {}

  config.secret_key  = dinelco[:secret_key] # di_sk_...
  config.environment = Rails.env.production? ? :production : :test
  config.logger      = Rails.logger

  # Detrás de un proxy o túnel, request.remote_ip puede no ser la IP de Dinelco.
  # config.verify_notification_ip = false

  # El aviso no está firmado: usalo solo para disparar una consulta.
  # config.on_notification = ->(notification) { DinelcoSyncJob.perform_later(notification.client_reference_id) }
end
