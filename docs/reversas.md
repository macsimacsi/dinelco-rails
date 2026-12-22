---
title: Reversas
description: Devolver un pago completo dentro de las 24 horas y confirmar que se hizo.
---
Dinelco permite reversar el total de un pago dentro de las 24 horas y solo para las marcas habilitadas. No hay reversas parciales por API. Tu clave necesita el permiso `payment:reversal`.

```ruby
Dinelco.client.reverse(
  operation_number: payment.operation_number,
  client_reference_id: payment.reference
)
```

## Confirmar el resultado

Consultá la sesión después de pedir la reversa. El pago queda en `VOIDED`:

```ruby
if Dinelco.client.session_by_reference(payment.reference).voided?
  payment.update!(status: "voided")
end
```

Dinelco también avisa con `payment.reversal.approved` o `payment.reversal.rejected`. En el callback los distinguís con `notification.reversal?`. Como con cualquier aviso, usalo para consultar.

`sync!`, del [primer pago](inicio-rapido.md), no toca un pago que ya está `paid`. Por eso la reversa se registra en un paso aparte, que alguien pidió a propósito.

## Errores

| Situación | Qué hacer |
|---|---|
| `e.code == "APPROVED_PAYMENT_NOT_FOUND_FOR_REVERSAL"` | El número de operación no corresponde a un pago aprobado |
| `e.unauthorized?` | La clave no tiene el permiso `payment:reversal` |
| Pasaron más de 24 horas | Coordiná la devolución con Dinelco |

Un pedido parcial, como devolver un solo producto, se resuelve fuera de la API. Tenelo en cuenta en tu política de devoluciones.
