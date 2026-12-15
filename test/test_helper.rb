# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "minitest/autorun"
require "webmock/minitest"
require "json"
require "dinelco"

module DinelcoTestHelper
  V1 = "https://test-checkout.dinelco.com.py/dinelco-checkout/api/v1"
  V3 = "https://test-checkout.dinelco.com.py/dinelco-checkout/api/v3"
  AUTH = { "Authorization" => "Bearer di_sk_test" }.freeze

  def setup
    super
    Dinelco.reset_configuration!
    Dinelco.configure { |c| c.secret_key = "di_sk_test" }
  end

  def json(body = {}, http: 200, **fields)
    { status: http, body: JSON.generate(body.merge(fields)), headers: { "Content-Type" => "application/json" } }
  end
end

Minitest::Test.include(DinelcoTestHelper)
