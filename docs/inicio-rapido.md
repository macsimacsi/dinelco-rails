---
title: Primer pago con Dinelco
description: De cero a un pago de prueba con Dinelco Checkout en una app Rails, archivo por archivo.
---
Al terminar esta guía tu tienda abre una sesión de Dinelco Checkout, muestra el formulario dentro de tu página y consulta el resultado para marcar el pedido.

**Necesitás:**

- Ruby 3.1 o superior y una app Rails 7.1 o superior con un modelo `Order` que tenga `total` en guaraníes.
- Una clave secreta de prueba (`di_sk_...`), que Dinelco entrega al dar de alta el comercio.
- Un dominio con HTTPS que Dinelco haya habilitado. El formulario **no carga en `localhost`**, así que para desarrollar usá un túnel con dominio fijo y pedí que lo registren.

## 1. Instalar

La gema todavía no está en RubyGems, así que se instala desde GitHub:

```ruby
gem "dinelco-rails", github: "macsimacsi/dinelco-rails"
```

```sh
bundle install
bin/rails generate dinelco:install
```

El generador crea `config/initializers/dinelco.rb` y monta el engine en `/dinelco`. Guardá la clave en las credenciales de Rails, nunca en el repositorio en texto plano:

```yaml
# bin/rails credentials:edit
dinelco:
  secret_key: "di_sk_..."
```

## 2. Un registro por intento de pago

Cada sesión necesita una referencia única. Con una tabla `payments`, el pedido se puede reintentar sin repetirla:

```ruby
# db/migrate/20260101000001_create_payments.rb
class CreatePayments < ActiveRecord::Migration[7.1]
  def change
    create_table :payments do |t|
      t.references :order, null: false, foreign_key: true
      t.integer :amount, null: false
      t.string :status, null: false, default: "pending"
      t.string :reference, index: { unique: true }
      t.text :integrity_token
      t.string :operation_number
      t.timestamps
    end
  end
end
```

```ruby
# app/models/payment.rb
class Payment < ApplicationRecord
  belongs_to :order

  enum :status, %w[pending paid voided review expired].index_by(&:itself)

  before_create { self.reference ||= "PED-#{order_id}-#{SecureRandom.hex(4)}" }

  # Abre la sesión y guarda el token que carga el iframe. Dura unos 10 minutos.
  def start_checkout!(origin:, return_url:)
    response = Dinelco.client.create_session(
      client_reference_id: reference,
      amount: amount,
      target_origin: origin,
      return_url: return_url,
      callback_url: "#{origin}/dinelco/notifications"
    )
    update!(integrity_token: response["integrityToken"])
  end

  def checkout_open?
    pending? && integrity_token.present? && created_at > 9.minutes.ago
  end

  # Pregunta a Dinelco cómo terminó. Es lo único que puede marcar el pago como pagado.
  def sync!
    session = Dinelco.client.session_by_reference(reference)

    with_lock do
      next if paid? || voided? || review?

      if session.paid?(amount: amount, reference: reference)
        update!(status: "paid", operation_number: session.operation_number, integrity_token: nil)
      elsif session.approved?
        update!(status: "review", operation_number: session.operation_number)
      elsif session.voided?
        update!(status: "voided")
      end
    end
  end
end
```

Agregá `has_many :payments` en `Order`. Un rechazo no cierra el pago: la sesión sigue abierta y el cliente puede probar con otra tarjeta en el mismo formulario.

## 3. Controladores y rutas

```ruby
# app/controllers/payments_controller.rb
class PaymentsController < ApplicationController
  # Buscá siempre dentro de los pedidos de quien compra (por ejemplo, current_user.orders).
  def create
    order = Order.find(params[:order_id])
    payment = order.payments.create!(amount: order.total)
    payment.start_checkout!(origin: request.base_url, return_url: order_url(order))
    redirect_to payment_url(payment)
  rescue Dinelco::ApiError, Dinelco::ConnectionError => e
    Rails.error.report(e, handled: true)
    redirect_to order_url(order), alert: "No pudimos iniciar el pago. Probá de nuevo."
  end

  def show
    @payment = Payment.find(params[:id])
    redirect_to order_url(@payment.order) unless @payment.checkout_open?
  end
end
```

```ruby
# app/controllers/payments/results_controller.rb
class Payments::ResultsController < ApplicationController
  # El formulario avisa que terminó y el navegador llega acá: recién ahora se consulta el estado.
  def show
    payment = Payment.find(params[:payment_id])
    payment.sync!
    redirect_to order_url(payment.order)
  rescue Dinelco::Error => e
    Rails.error.report(e, handled: true)
    redirect_to order_url(payment.order), notice: "Estamos confirmando tu pago."
  end
end
```

```ruby
# config/routes.rb
Rails.application.routes.draw do
  mount Dinelco::Engine => "/dinelco"

  resources :orders, only: :show do
    resources :payments, only: :create
  end
  resources :payments, only: :show do
    resource :result, only: :show, module: :payments
  end
end
```

El botón va en la página del pedido:

```erb
<%= button_to "Pagar con tarjeta", order_payments_path(@order) %>
```

## 4. Mostrar el formulario

```erb
<%# app/views/payments/show.html.erb %>
<% content_for :head do %><meta name="turbo-cache-control" content="no-cache"><% end %>
<%= dinelco_checkout(@payment.integrity_token,
      data: { controller: "dinelco", dinelco_verify_url_value: payment_result_path(@payment) }) %>
```

Tu layout tiene que incluir `<%= yield :head %>` dentro de `<head>`; las apps nuevas de Rails ya lo traen. La etiqueta evita que Turbo muestre una copia vieja del formulario al volver atrás.

El helper dibuja el iframe y un formulario oculto con el token. Este controlador de Stimulus lo envía y escucha el resultado:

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
      if (!status) return
      this.dispatch("status", { detail: { status, data: event.data } })
      // Tras un rechazo el cliente puede reintentar en el mismo formulario.
      if (status !== "payment.failed" && this.hasVerifyUrlValue) window.location.assign(this.verifyUrlValue)
    }
    window.addEventListener("message", this.listener)
    this.formTarget.submit()
  }

  disconnect() { window.removeEventListener("message", this.listener) }
}
```

## 5. Atender los avisos

```ruby
# app/jobs/payment_sync_job.rb
class PaymentSyncJob < ApplicationJob
  retry_on Dinelco::ConnectionError, wait: :polynomially_longer, attempts: 5

  def perform(payment)
    payment.sync!
  end
end
```

```ruby
# config/initializers/dinelco.rb
Dinelco.configure do |config|
  dinelco = Rails.application.credentials.dinelco || {}

  config.secret_key  = dinelco[:secret_key]
  config.environment = Rails.env.production? ? :production : :test
  config.logger      = Rails.logger

  config.on_notification = ->(notification) do
    payment = Payment.find_by(reference: notification.client_reference_id)
    PaymentSyncJob.perform_later(payment) if payment
  end
end
```

Los avisos no están firmados y no se reintentan. Por eso solo disparan una consulta, y por eso también necesitás el job de [Avisos y consulta](avisos.md).

## 6. Probar

| Tarjeta | Número | Caso |
|---|---|---|
| Visa | 4456 5300 0000 1005 | Aprobada sin desafío |
| Mastercard | 5200 0000 0000 2235 | Aprobada sin desafío |
| Visa | terminada en 1096 | Desafío 3DS, código 1234 |
| Mastercard | terminada en 2151 | Desafío 3DS, código 1234 |

Para provocar un rechazo usá un vencimiento pasado o un CVV distinto.

## Qué sigue

- [Avisos y consulta](avisos.md): cómo no perder pagos aunque un aviso no llegue.
- [Tips de implementación](tips.md): los errores más comunes y cómo evitarlos.
- [Pasar a producción](produccion.md): qué pedirle a Dinelco y qué revisar.
