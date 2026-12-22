---
title: Referencia
description: Todos los métodos públicos, sus parámetros y la configuración.
---
Los parámetros marcados con `?` son opcionales. Ante un error HTTP, todos lanzan `Dinelco::ApiError`.

## Cliente: `Dinelco.client`

| Método | Parámetros | Devuelve |
|---|---|---|
| `create_session` | `client_reference_id`, `amount`, `target_origin`, `currency?`, `callback_url?`, `return_url?`, `line_items?`, `metadata?`, `customer?` | `Response` con `integrityToken`, `sessionId` y `expirationDate` |
| `session` | `session_id` (posicional) | `Session` |
| `session_by_reference` | `client_reference_id` (posicional) | `Session` |
| `reverse` | `operation_number`, `client_reference_id?` | `Response` |
| `create_registry_session` | `client_reference_id`, `target_origin`, `callback_url?`, `return_url?`, `customer?` | `Response` con `integrityToken` |
| `pay_with_token` | `client_reference_id`, `amount`, `token_id`, `currency?`, `metadata?`, `customer?` | `Session` |
| `token_payment` | `client_reference_id` (posicional) | `Session` |

## Sesión

| Método | Contenido |
|---|---|
| `paid?(amount:, reference:)` | Aprobado, con operación, en `PYG`, por ese monto y con esa referencia |
| `payment_status` | `nil`, `"PROCESSING"`, `"APPROVED"`, `"REJECTED"` o `"VOIDED"` |
| `processing?`, `approved?`, `rejected?`, `voided?` | Un método por estado |
| `pending?` | Todavía no hay pago o se está procesando |
| `session_status` | `"REQUIRES_PAYMENT"` o `"SUCCESS"` |
| `operation_number`, `authorization_code` | Datos del pago |
| `session_id`, `client_reference_id`, `amount`, `currency`, `to_h` | Resto de los datos |

## Vistas

`dinelco_checkout(token, **html)` y `dinelco_registry(token, **html)` dibujan el iframe y el formulario oculto. Hace falta el controlador de Stimulus del [primer pago](inicio-rapido.md).

## Configuración

| Opción | Por defecto | Detalle |
|---|---|---|
| `secret_key` | | Clave `di_sk_...`, solo en el servidor |
| `environment` | `:test` | `:test` o `:production` |
| `on_notification` | `nil` | Se llama con cada aviso aceptado |
| `verify_notification_ip` | `true` | Filtrar los avisos por IP |
| `notification_ips` | según entorno | IPs o rangos aceptados |
| `logger` | `nil` | Registra método, URL y código HTTP |
| `open_timeout`, `read_timeout` | `10`, `30` | En segundos |
| `host` | según entorno | Para usar otro servidor |

## Más de un comercio

```ruby
client = Dinelco::Client.new(secret_key: store.dinelco_secret_key)
client.session_by_reference("PED-42-9f3a1c20")
```

## Sin Rails

```ruby
require "dinelco"

Dinelco.configure do |config|
  config.secret_key = ENV.fetch("DINELCO_SECRET_KEY")
end
```

El cliente funciona en cualquier programa Ruby. El engine, los helpers y el generador necesitan Rails.
