---
title: Tarjetas guardadas
description: Catastrar una tarjeta y cobrar con un toque, con cuidado de no cobrar dos veces.
---
El cliente registra la tarjeta una vez y después paga sin volver a escribirla. Tu clave necesita el permiso `payment:create` para cobrar así; pedíselo a Dinelco.

> El cobro con token usa la API v3 y no se pudo probar en el entorno de pruebas, porque la clave disponible no tenía ese permiso.

## 1. Abrir el catastro

```ruby
reference = "REG-#{user.id}-#{SecureRandom.hex(4)}"
response = Dinelco.client.create_registry_session(
  client_reference_id: reference,
  target_origin: request.base_url,
  callback_url: "#{request.base_url}/dinelco/notifications"
)
@integrity_token = response["integrityToken"]
card_registrations.create!(reference: reference, session_id: response["sessionId"], status: "pending")
```

```erb
<%= dinelco_registry(@integrity_token, data: { controller: "dinelco" }) %>
```

El catastro exige un desafío 3DS. Si el banco no lo pide, Dinelco cancela el registro; avisale al cliente que puede probar con otra tarjeta.

## 2. Guardar el token con cuidado

El `tokenId` llega **solo en el aviso**, que no está firmado. Antes de guardarlo comprobá que el catastro sea tuyo, que siga pendiente y que Dinelco lo dé por exitoso:

```ruby
Dinelco.configure do |config|
  config.on_notification = ->(notification) do
    next unless notification.registry?

    registration = CardRegistration.pending.find_by(reference: notification.client_reference_id)
    next unless registration
    next unless Dinelco.client.session(registration.session_id).session_status == "SUCCESS"

    registration.save_card!(notification.registry_info["paymentMethodInfo"])
  end
end
```

La consulta usa el `session_id` que guardaste vos, no el que trae el aviso. No desactives el filtro de IP si usás el catastro: acá el aviso trae un dato que no podés consultar después.

Si ya tenés un `on_notification` para los pagos, sumá esta rama al mismo callback, porque hay uno solo.

## 3. Cobrar

```ruby
result = Dinelco.client.pay_with_token(
  client_reference_id: payment.reference, amount: payment.amount, token_id: card.token_id
)
result.paid?(amount: payment.amount, reference: payment.reference)
```

## 4. Si el cobro no responde

Un timeout no significa que no se haya cobrado. Consultá con la misma referencia antes de intentar de nuevo:

```ruby
begin
  result = Dinelco.client.pay_with_token(
    client_reference_id: payment.reference, amount: payment.amount, token_id: card.token_id
  )
rescue Dinelco::ConnectionError
  result = Dinelco.client.token_payment(payment.reference)
end
```

Los pagos con token se consultan con `token_payment`, no con `session_by_reference`. Si usás los dos tipos, guardá en `payments` cuál es cada uno para que la conciliación llame al método correcto.
