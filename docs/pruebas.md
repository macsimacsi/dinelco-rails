---
title: Probar la integración
description: Tests que cubren avisos, consultas y montos sin depender de Dinelco.
---
Con [WebMock](https://github.com/bblimke/webmock) en el grupo `test` podés simular las respuestas de Dinelco.

```ruby
# test/integration/dinelco_notification_test.rb
require "test_helper"
require "webmock/minitest"

class DinelcoNotificationTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  DINELCO_IP = "190.128.216.70"

  setup do
    Dinelco.configuration.secret_key = "di_sk_test"
    @payment = Order.create!(total: 150_000).payments.create!(amount: 150_000)
  end

  test "un aviso consulta a Dinelco y marca el pago" do
    stub_session(status: "APPROVED", amount: 150_000)

    perform_enqueued_jobs { notify }

    assert_response :success
    assert_predicate @payment.reload, :paid?
  end

  test "si la consulta no lo confirma, sigue pendiente" do
    stub_session(status: "REJECTED", amount: 150_000)

    perform_enqueued_jobs { notify }

    assert_predicate @payment.reload, :pending?
  end

  test "un monto distinto queda en revisión" do
    stub_session(status: "APPROVED", amount: 1_000)

    perform_enqueued_jobs { notify }

    assert_predicate @payment.reload, :review?
  end

  test "un aviso desde otra IP se rechaza" do
    notify(ip: "198.51.100.7")

    assert_response :forbidden
    assert_no_enqueued_jobs
  end

  private

  def notify(ip: DINELCO_IP)
    post "/dinelco/notifications", as: :json, env: { "REMOTE_ADDR" => ip },
                                   params: { clientReferenceId: @payment.reference }
  end

  def stub_session(status:, amount:)
    body = { clientReferenceId: @payment.reference, sessionStatus: "SUCCESS",
             payment: { status: status, amount: amount, currency: "PYG", operationNumber: "555" } }
    stub_request(:get, "https://test-checkout.dinelco.com.py/dinelco-checkout/api/v1/checkout-session")
      .with(query: { clientReferenceId: @payment.reference })
      .to_return(body: body.to_json)
  end
end
```

## Recorrido manual en el entorno de pruebas

Los tests comprueban tu código contra el formato conocido, no contra Dinelco. En el entorno de pruebas recorré también estos casos:

- [ ] Pago aprobado sin desafío 3DS.
- [ ] Pago aprobado con desafío 3DS.
- [ ] Rechazo y reintento con otra tarjeta en el mismo formulario.
- [ ] Cerrar la pestaña apenas se aprueba. El job de conciliación tiene que resolverlo.
- [ ] Reversa dentro de las 24 horas.

Las tarjetas de prueba están en el [primer pago](inicio-rapido.md).
