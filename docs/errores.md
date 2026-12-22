---
title: Errores frecuentes
description: Del síntoma a la causa, con el arreglo para cada caso.
---
## Tres clases de error

```ruby
begin
  payment.start_checkout!(origin: request.base_url, return_url: return_url)
rescue Dinelco::ApiError => e
  e.code          # código de Dinelco, si vino
  e.http_status   # 401, 404...
  e.unauthorized? # clave inválida o sin permiso
  e.not_found?
rescue Dinelco::ConnectionError
  # Timeout, DNS o TLS: no se sabe si Dinelco procesó el pedido.
end
```

`Dinelco::ConfigurationError` indica que falta la clave. Las tres heredan de `Dinelco::Error`.

## Síntomas

### El formulario aparece en blanco

Abrí la consola del navegador:

- **`frame-ancestors`:** Dinelco no tiene registrado tu dominio, o estás en `localhost`.
- **`frame-src` o `form-action`:** falta habilitarlos en tu [CSP](tips.md).
- **Sin errores:** el controlador de Stimulus no se registró y nadie envió el formulario oculto, o el token ya venció.

### Los avisos dan 403

La IP que ve Rails no es de Dinelco. Buscá `aviso rechazado desde` en el log. Si aparece la IP de tu CDN, seguí [Detrás de un proxy](avisos.md). Si aparece otra IP de Dinelco, agregala en `notification_ips`.

### El pago se aprobó pero el pedido sigue pendiente

El aviso se perdió o los jobs no corren. Consultalo a mano:

```ruby
Dinelco.client.session_by_reference("PED-42-9f3a1c20").payment_status
```

Si dice `APPROVED`, ejecutá `payment.sync!` y revisá la conciliación.

### `paid?` da `false` con un pago aprobado

El monto o la referencia no coinciden, o falta el número de operación. Mirá `session.to_h` y compará.

### 401 o 403 solo al reversar o cobrar con token

La clave funciona, pero le falta un permiso: `payment:reversal` o `payment:create`.

### `Entorno desconocido: :staging`

Dinelco usa `:test` y `:production`.
