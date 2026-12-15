# frozen_string_literal: true

require "test_helper"

class ClientTest < Minitest::Test
  def test_create_session
    stub = stub_request(:post, "#{V1}/checkout-session")
           .with(headers: AUTH, body: { clientReferenceId: "PED-1-1", amount: 150_000, currency: "PYG",
                                        targetOrigin: "https://x.py", returnUrl: "https://x.py/ok" }.to_json)
           .to_return(json({ integrityToken: "jwt", expirationDate: "2026-12-15T13:00:00Z", sessionId: 17_176 },
                           http: 201))
    res = Dinelco.client.create_session(client_reference_id: "PED-1-1", amount: "150000.00",
                                        target_origin: "https://x.py", return_url: "https://x.py/ok")
    assert_requested stub
    assert_equal "jwt", res["integrityToken"]
  end

  def test_production_host
    Dinelco.configuration.environment = :production
    stub = stub_request(:get, "https://checkout.dinelco.com.py/dinelco-checkout/api/v1/checkout-session/5")
           .to_return(json(sessionId: 5, sessionStatus: "REQUIRES_PAYMENT"))
    assert_equal "REQUIRES_PAYMENT", Dinelco.client.session(5).session_status
    assert_requested stub
  end

  def test_session_by_reference_escapes
    stub = stub_request(:get, "#{V1}/checkout-session?clientReferenceId=PED%201")
           .to_return(json(clientReferenceId: "PED 1", payment: { status: "approved" }))
    assert_predicate Dinelco.client.session_by_reference("PED 1"), :approved?
    assert_requested stub
  end

  def test_reverse_error_code
    stub_request(:post, "#{V1}/payment/reversal")
      .with(body: { operationNumber: "99", clientReferenceId: "PED-1-1" }.to_json)
      .to_return(json({ errorCode: "APPROVED_PAYMENT_NOT_FOUND_FOR_REVERSAL", message: ["No encontrado"] },
                      http: 400))
    error = assert_raises(Dinelco::ApiError) do
      Dinelco.client.reverse(operation_number: 99, client_reference_id: "PED-1-1")
    end
    assert_equal "APPROVED_PAYMENT_NOT_FOUND_FOR_REVERSAL", error.code
    assert_match "No encontrado", error.message
  end

  def test_not_found_and_unauthorized
    stub_request(:get, "#{V1}/checkout-session/1").to_return(status: 404, body: "")
    assert_predicate assert_raises(Dinelco::ApiError) { Dinelco.client.session(1) }, :not_found?
    stub_request(:get, "#{V1}/checkout-session/2").to_return(status: 401, body: "")
    assert_predicate assert_raises(Dinelco::ApiError) { Dinelco.client.session(2) }, :unauthorized?
  end

  def test_registry_session
    stub = stub_request(:post, "#{V1}/checkout-session/registry")
           .with { |r| JSON.parse(r.body).values_at("amount", "clientReferenceId") == [0, "REG-1"] }
           .to_return(json({ integrityToken: "jwt", sessionId: 3 }, http: 201))
    Dinelco.client.create_registry_session(client_reference_id: "REG-1", target_origin: "https://x.py")
    assert_requested stub
  end

  def test_pay_with_token_v3
    stub = stub_request(:post, "#{V3}/payment")
           .with { |r| JSON.parse(r.body)["paymentMethod"] == { "tokenId" => "tok" } }
           .to_return(json(clientReferenceId: "PED-2-1", status: "APPROVED", operationNumber: 123,
                           amount: 5000, currency: "PYG", authorizationCode: "A1"))
    payment = Dinelco.client.pay_with_token(client_reference_id: "PED-2-1", amount: 5000, token_id: "tok")
    assert_requested stub
    assert payment.paid?(amount: 5000, reference: "PED-2-1")
    assert_equal "123", payment.operation_number
  end

  def test_token_payment_lookup
    stub = stub_request(:get, "#{V3}/payment/PED-2-1").to_return(json(status: "PROCESSING"))
    assert_predicate Dinelco.client.token_payment("PED-2-1"), :pending?
    assert_requested stub
  end

  def test_requires_secret_key
    Dinelco.configuration.secret_key = nil
    assert_raises(Dinelco::ConfigurationError) { Dinelco.client }
  end

  def test_timeout
    stub_request(:get, "#{V1}/checkout-session/1").to_timeout
    assert_raises(Dinelco::ConnectionError) { Dinelco.client.session(1) }
  end
end
