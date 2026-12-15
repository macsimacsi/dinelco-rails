# dinelco-rails

Integración de **Dinelco Checkout** (red Bepsa) para Ruby on Rails: pago con tarjeta en un iframe
(incluye 3DS), consulta del estado, reversa, catastro de tarjetas y pago con un toque.

- Cliente en Ruby puro (`Net::HTTP`), usable fuera de Rails.
- Rails engine opcional que recibe los avisos y te avisa para que consultes el estado real.
- Probado con Ruby 3.2 a 3.4 y Rails 7.1 a 8.1.

> Dinelco no publica su documentación en internet: la entrega al comercio durante el alta
> (`https://test-checkout.dinelco.com.py/dinelco-checkout/docs/es/`). Esta gema se armó con esa
> información tal como la describen integraciones públicas. Revisá la sección **A verificar**.

## Instalación

```ruby
# Gemfile
gem "dinelco-rails", github: "macsimacsi/dinelco-rails"
```

```sh
bin/rails generate dinelco:install
```

```yaml
# bin/rails credentials:edit
dinelco:
  secret_key: "di_sk_..."
```

| Entorno | Host |
|---|---|
| `:test` (por defecto) | `https://test-checkout.dinelco.com.py` |
| `:production` | `https://checkout.dinelco.com.py` |

Autenticación: `Authorization: Bearer di_sk_...`. La clave es secreta y solo va en el servidor.
Para reversas necesita el permiso `payment:reversal`; para cobrar con tarjetas guardadas, `payment:create`.

El iframe solo carga en dominios que Dinelco registra (`frame-ancestors`), así que pediles que
habiliten el tuyo. No acepta `localhost`.

## Flujo de pago

1. **Crear la sesión** (una referencia única por intento):

   ```ruby
   checkout = Dinelco.client.create_session(
     client_reference_id: "PED-#{order.id}-#{attempt}",
     amount: order.total,                         # guaraníes enteros
     target_origin: request.base_url,             # origen donde se embebe el iframe
     return_url: order_url(order),
     callback_url: "#{request.base_url}/dinelco/notifications",
     metadata: { pedido: order.id.to_s }
   )
   @token = checkout["integrityToken"]            # dura unos 10 minutos (expirationDate)
   ```

2. **Mostrar el iframe:**

   ```erb
   <%= dinelco_checkout(@token, data: { controller: "dinelco" }) %>
   ```

   El helper dibuja el iframe `dinelcoCheckout` y un formulario oculto que hace POST del token
   (campo `JWT`) a `/d/api/checkout-session/validate`. Este Stimulus lo envía y escucha los eventos:

   ```js
   // app/javascript/controllers/dinelco_controller.js
   import { Controller } from "@hotwired/stimulus"

   export default class extends Controller {
     static targets = ["form"]
     static values = { verifyUrl: String }

     connect() {
       this.origin = this.element.dataset.dinelcoOrigin
       this.listener = (event) => {
         if (event.origin !== this.origin) return
         const status = event.data?.paymentStatus || event.data?.registryStatus
         if (status) this.dispatch("status", { detail: { status, data: event.data } })
         // payment.success / payment.failed / registry.success / registry.failed / registry.cancel
         if (status && this.hasVerifyUrlValue) window.location.assign(this.verifyUrlValue)
       }
       window.addEventListener("message", this.listener)
       this.formTarget.submit()
     }

     disconnect() { window.removeEventListener("message", this.listener) }
   }
   ```

   El evento del navegador **no confirma el pago**: usalo para ir a una página que consulte el estado.

3. **Consultar el estado** (la única fuente de verdad):

   ```ruby
   session = Dinelco.client.session_by_reference("PED-#{order.id}-#{attempt}")
   session.payment_status # nil, "PROCESSING", "APPROVED", "REJECTED", "VOIDED"
   if session.paid?(amount: order.total, reference: "PED-#{order.id}-#{attempt}")
     order.paid!(session.operation_number)
   end
   ```

   `paid?` exige `APPROVED`, número de operación, moneda `PYG`, el monto exacto y la misma referencia.
   Tras un rechazo la sesión sigue abierta y el cliente puede reintentar en el mismo iframe.

4. **Avisos.** Dinelco hace POST a `callback_url` (o a la URL por defecto del comercio).
   **No están firmados y no se reintentan.** El engine solo acepta las IPs de Dinelco
   (prueba `190.128.216.70`, producción `190.128.216.66` y `.67`), publica `notification.dinelco`
   y responde 200:

   ```ruby
   config.on_notification = ->(notification) do
     DinelcoSyncJob.perform_later(notification.client_reference_id)  # el job consulta y decide
   end
   ```

   Como no hay reintentos, programá además un job que consulte los pagos pendientes cada pocos
   minutos. Si tu app está detrás de un proxy que no deja ver la IP real, configurá
   `config.verify_notification_ip = false` y apoyate solo en la consulta.

## Reversa

```ruby
Dinelco.client.reverse(operation_number: order.dinelco_operation, client_reference_id: ref)
```

Total, dentro de las 24 h y solo para marcas habilitadas. Errores como
`APPROVED_PAYMENT_NOT_FOUND_FOR_REVERSAL` llegan en `Dinelco::ApiError#code`. Dinelco avisa el
resultado con `event: "payment.reversal.approved"` o `"payment.reversal.rejected"`.

## Tarjetas guardadas (pago con un toque)

```ruby
registry = Dinelco.client.create_registry_session(client_reference_id: "REG-#{user.id}-#{SecureRandom.hex(3)}",
                                                  target_origin: request.base_url,
                                                  callback_url: "#{request.base_url}/dinelco/notifications")
# Vista: <%= dinelco_registry(registry["integrityToken"], data: { controller: "dinelco" }) %>

# En el aviso del catastro llega notification.registry_info:
#   { "status" => "SUCCESSFUL", "paymentMethodInfo" => { "tokenId" => "...", "cardBrand" => "VSA", ... } }

payment = Dinelco.client.pay_with_token(client_reference_id: ref, amount: 50_000, token_id: card.token_id)
payment.paid?(amount: 50_000, reference: ref)

# Si el cobro no respondió (timeout), consultá ANTES de reintentar para no cobrar dos veces:
Dinelco.client.token_payment(ref)
```

El catastro exige 3DS con desafío: si el banco no lo pide, Dinelco cancela el catastro.

## Tarjetas de prueba

| Tarjeta | Número | Caso |
|---|---|---|
| Visa | 4456 5300 0000 1005 | Aprobada sin desafío |
| Mastercard | 5200 0000 0000 2235 | Aprobada sin desafío |
| Visa | terminada en 1096 | Desafío 3DS (OTP 1234) |
| Mastercard | terminada en 2151 | Desafío 3DS (OTP 1234) |

Para un rechazo usá un vencimiento pasado o un CVV distinto.

## A verificar con la documentación oficial

- **Forma exacta de los avisos.** La gema toma `clientReferenceId` del cuerpo o de `data`, y
  `registryInfo` para el catastro. No se probó con un aviso real.
- **El `tokenId` del catastro llega solo en el aviso**, que no está firmado. Antes de guardarlo,
  verificá la IP, que el catastro esté pendiente y que `session(session_id).session_status == "SUCCESS"`.
- **Pago con token (v3)** no se pudo probar en sandbox: la clave de prueba no tiene `payment:create`.
- Las IPs de los avisos las informó Dinelco en noviembre de 2026; pueden cambiar
  (`config.notification_ips = [...]`).

## Desarrollo

```sh
bundle install
bundle exec rake test
bundle exec rubocop
```
