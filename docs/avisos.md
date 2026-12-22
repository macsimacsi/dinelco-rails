---
title: Avisos y consulta
description: Por qué un aviso de Dinelco no alcanza para dar un pago por bueno y cómo conciliar los pendientes.
---
> Los avisos de Dinelco **no están firmados y no se reintentan**. La única fuente de verdad es la consulta: `Dinelco.client.session_by_reference`.

## Qué hace el engine

1. Mira la IP de origen. Si no es de Dinelco, responde `403` y no llama a nada.
2. Publica `notification.dinelco` en `ActiveSupport::Notifications` y llama a `on_notification`.
3. Responde `200` con `{"received":true}`, exista o no la referencia.

| Entorno | IPs aceptadas |
|---|---|
| `:test` | `190.128.216.70` |
| `:production` | `190.128.216.66`, `190.128.216.67` |

Dinelco informó estas IPs en noviembre de 2026. Si cambian, configuralas:

```ruby
Dinelco.configure do |config|
  config.notification_ips = %w[190.128.216.66 190.128.216.67]
end
```

## Detrás de un proxy o CDN

El filtro usa `request.remote_ip`. Si tu app está detrás de Cloudflare u otro CDN con IPs públicas, Rails puede ver la IP del CDN y rechazar todos los avisos. Hay dos salidas:

**Declarar los proxies de confianza.** Rails descarta esas IPs y encuentra la original. Usá los rangos que publica tu proveedor:

```ruby
# config/environments/production.rb
Rails.application.configure do
  config.action_dispatch.trusted_proxies =
    ActionDispatch::RemoteIp::TRUSTED_PROXIES + %w[203.0.113.0/24].map { |range| IPAddr.new(range) }
end
```

**Desactivar el filtro.** Es aceptable porque el aviso solo dispara una consulta. Cualquiera podría provocar consultas de más, así que limitá la cantidad de pedidos a esa ruta:

```ruby
Dinelco.configure do |config|
  config.verify_notification_ip = false
end
```

## Consultar

```ruby
session = Dinelco.client.session_by_reference(payment.reference)
session.payment_status # nil, "PROCESSING", "APPROVED", "REJECTED" o "VOIDED"
session.paid?(amount: payment.amount, reference: payment.reference)
```

`paid?` exige las cinco cosas a la vez: estado `APPROVED`, número de operación, moneda `PYG`, el monto exacto y la misma referencia. Usalo en lugar de comparar `payment_status` a mano.

## Conciliar los pendientes

Como no hay reintentos, un aviso perdido no vuelve. Este job no es opcional:

```ruby
# app/jobs/reconcile_payments_job.rb
class ReconcilePaymentsJob < ApplicationJob
  def perform
    Payment.pending.where(created_at: ..2.minutes.ago).find_each do |payment|
      reconcile(payment)
    rescue Dinelco::Error => e
      Rails.error.report(e, handled: true, context: { payment_id: payment.id })
    end
  end

  private

  def reconcile(payment)
    payment.sync!
    payment.update!(status: "expired") if payment.pending? && payment.created_at < 1.day.ago
  rescue Dinelco::ApiError => e
    raise unless e.not_found?

    payment.update!(status: "expired") if payment.created_at < 1.hour.ago
  end
end
```

Programalo cada pocos minutos. Con Solid Queue:

```yaml
# config/recurring.yml
production:
  reconcile_payments:
    class: ReconcilePaymentsJob
    schedule: every 3 minutes
```

## Datos del aviso

| Método | Contenido |
|---|---|
| `client_reference_id` | Tu referencia, para buscar el pago |
| `session_id` | La sesión de Dinelco |
| `event`, `reversal?` | Nombre del evento y si es de una reversa |
| `registry?`, `registry_info` | Datos del catastro de una [tarjeta](tarjetas.md) |

La forma exacta de los avisos no se verificó con uno real. La gema busca la referencia en el cuerpo y dentro de `data`. Guardá los primeros que recibas en staging, sin datos personales, y comparalos.
