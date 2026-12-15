# frozen_string_literal: true

require "test_helper"
require "rails"
require "action_controller/railtie"
require "dinelco/engine"
require "rack/test"

class DummyApp < Rails::Application
  config.root = File.expand_path("dummy", __dir__)
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "x" * 64
  config.hosts.clear
end
DummyApp.initialize!
DummyApp.routes.draw { mount Dinelco::Engine => "/dinelco" }

class EngineTest < Minitest::Test
  include Rack::Test::Methods

  def app = DummyApp

  def notify(body, ip:)
    post "/dinelco/notifications", JSON.generate(body), "CONTENT_TYPE" => "application/json", "REMOTE_ADDR" => ip
  end

  def test_notification_from_dinelco_ip
    received = []
    Dinelco.configuration.on_notification = ->(n) { received << n.client_reference_id }
    notify({ clientReferenceId: "PED-1-1", sessionId: 5 }, ip: "190.128.216.70")
    assert_equal 200, last_response.status
    assert_equal ["PED-1-1"], received
  end

  def test_reversal_reference_inside_data
    received = []
    Dinelco.configuration.on_notification = ->(n) { received << [n.event, n.client_reference_id, n.reversal?] }
    notify({ event: "payment.reversal.approved", data: { clientReferenceId: "PED-1-1" } }, ip: "190.128.216.70")
    assert_equal [["payment.reversal.approved", "PED-1-1", true]], received
  end

  def test_rejects_other_ips_and_production_ips_in_test
    called = false
    Dinelco.configuration.on_notification = ->(_) { called = true }
    notify({ clientReferenceId: "x" }, ip: "1.2.3.4")
    assert_equal 403, last_response.status
    notify({ clientReferenceId: "x" }, ip: "190.128.216.66")
    assert_equal 403, last_response.status
    refute called
  end

  def test_ip_check_can_be_disabled
    Dinelco.configuration.verify_notification_ip = false
    notify({ clientReferenceId: "x" }, ip: "1.2.3.4")
    assert_equal 200, last_response.status
  end
end

class CheckoutHelperTest < Minitest::Test
  def test_checkout_markup
    html = ActionView::Base.empty.dinelco_checkout("jwt123", data: { controller: "dinelco" })
    assert_includes html, 'name="dinelcoCheckout"'
    assert_includes html, 'action="https://test-checkout.dinelco.com.py/d/api/checkout-session/validate"'
    assert_includes html, 'target="dinelcoCheckout"'
    assert_includes html, 'name="JWT" value="jwt123"'
    assert_includes html, 'data-controller="dinelco"'
    assert_includes html, 'data-dinelco-origin="https://test-checkout.dinelco.com.py"'
  end

  def test_registry_markup
    html = ActionView::Base.empty.dinelco_registry("jwt")
    assert_includes html, 'action="https://test-checkout.dinelco.com.py/d/api/registry/validate"'
    assert_includes html, 'id="registryForm"'
  end
end
