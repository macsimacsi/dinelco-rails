# frozen_string_literal: true

require "ipaddr"

module Dinelco
  # Configuración global.
  class Configuration
    HOSTS = {
      test: "https://test-checkout.dinelco.com.py",
      production: "https://checkout.dinelco.com.py"
    }.freeze

    # IPs desde las que Dinelco envía los avisos (informadas por Dinelco en noviembre de 2026).
    NOTIFICATION_IPS = {
      test: %w[190.128.216.70],
      production: %w[190.128.216.66 190.128.216.67]
    }.freeze

    attr_accessor :secret_key, :environment, :host, :open_timeout, :read_timeout, :logger,
                  :on_notification, :notification_ips, :verify_notification_ip

    def initialize
      @environment = :test
      @open_timeout = 10
      @read_timeout = 30
      @verify_notification_ip = true
    end

    def base_url
      host || HOSTS.fetch(environment.to_sym) do
        raise ConfigurationError, "Entorno desconocido: #{environment.inspect} (usá :test o :production)"
      end
    end

    def api_url(version = 1)
      "#{base_url}/dinelco-checkout/api/v#{version}"
    end

    # Formulario que carga el checkout dentro del iframe.
    def checkout_validate_url
      "#{base_url}/d/api/checkout-session/validate"
    end

    def registry_validate_url
      "#{base_url}/d/api/registry/validate"
    end

    def allowed_notification_ips
      notification_ips || NOTIFICATION_IPS.fetch(environment.to_sym, [])
    end

    def notification_ip_allowed?(ip)
      return true unless verify_notification_ip

      ip = ip.to_s.delete_prefix("::ffff:")
      allowed_notification_ips.any? { |allowed| IPAddr.new(allowed).include?(ip) }
    rescue IPAddr::InvalidAddressError
      false
    end

    def require!(*names)
      missing = names.select { |name| public_send(name).to_s.empty? }
      return if missing.empty?

      raise ConfigurationError, "Falta configurar Dinelco: #{missing.join(', ')}"
    end
  end
end
