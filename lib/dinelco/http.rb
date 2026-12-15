# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

module Dinelco
  # Envoltorio mínimo sobre Net::HTTP, sin dependencias externas.
  class HTTP
    NETWORK_ERRORS = [
      Timeout::Error, Errno::ECONNREFUSED, Errno::ECONNRESET, Errno::EHOSTUNREACH,
      SocketError, OpenSSL::SSL::SSLError, Net::HTTPBadResponse, EOFError
    ].freeze

    def initialize(base_url, config, headers: {})
      @base_url = base_url
      @config = config
      @headers = headers
    end

    def request(method, path, body = nil)
      uri = URI.join(@base_url.end_with?("/") ? @base_url : "#{@base_url}/", path.delete_prefix("/"))
      req = build_request(method, uri, body)
      log("→ #{method.upcase} #{uri}")
      res = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
                                                open_timeout: @config.open_timeout,
                                                read_timeout: @config.read_timeout) do |http|
        http.request(req)
      end
      log("← #{res.code}")
      Response.new(res.code.to_i, parse(res.body))
    rescue *NETWORK_ERRORS => e
      raise ConnectionError, "No se pudo conectar con Dinelco: #{e.class}: #{e.message}"
    end

    private

    def build_request(method, uri, body)
      klass = { get: Net::HTTP::Get, post: Net::HTTP::Post, put: Net::HTTP::Put,
                delete: Net::HTTP::Delete }.fetch(method)
      req = klass.new(uri)
      req["Content-Type"] = "application/json"
      req["Accept"] = "application/json"
      @headers.each { |k, v| req[k] = v }
      req.body = JSON.generate(body) if body
      req
    end

    def parse(body)
      return {} if body.nil? || body.strip.empty?

      JSON.parse(body)
    rescue JSON::ParserError
      { "raw" => body }
    end

    def log(message)
      @config.logger&.debug("[dinelco] #{message}")
    end
  end
end
