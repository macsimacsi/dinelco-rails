---
title: Pasar a producción
description: Qué pedirle a Dinelco y qué revisar antes de cobrar.
---
## Qué pedirle a Dinelco

- [ ] Clave secreta de producción.
- [ ] Permiso `payment:reversal`, para hacer reversas por API.
- [ ] Permiso `payment:create`, si vas a cobrar con tarjetas guardadas.
- [ ] Alta de tu dominio de producción para que cargue el formulario.
- [ ] Las IPs actuales de los avisos y las marcas que aceptan reversa.
- [ ] La documentación vigente. No es pública: la entregan al comercio.

## Configuración

- [ ] `config.environment` en `:production`, solo en el servidor que cobra de verdad.
- [ ] `frame_src` y `form_action` incluyen `https://checkout.dinelco.com.py` si usás CSP.
- [ ] `request.base_url` devuelve tu dominio con `https`.
- [ ] `request.remote_ip` muestra la IP real y no la de tu CDN.
- [ ] El firewall o CDN deja pasar `POST /dinelco/notifications` sin captcha ni desafío.

Para revisar que la ruta existe:

```sh
curl -i -X POST https://tu-dominio.com.py/dinelco/notifications -H "Content-Type: application/json" -d '{}'
```

Desde tu máquina lo correcto es `403`, porque no es una IP de Dinelco. Para distinguirlo de un bloqueo de tu CDN, buscá `aviso rechazado desde` en el log de Rails: ahí también vas a ver qué IP recibe tu app.

## Operación

- [ ] El job de [conciliación](avisos.md) está programado y corrió al menos una vez.
- [ ] Los jobs se ejecutan: sin ellos, los avisos se reciben pero nadie consulta el pago.
- [ ] Hay una alerta para pagos en `review` y para pendientes de más de una hora.
- [ ] Soporte puede ver la referencia y el número de operación.

## Primer cobro real

Hacé una compra por un monto chico, comprobá que quede pagada y reversala dentro de las 24 horas. Hasta donde sabemos, la gema no se probó todavía contra los servidores de Dinelco, así que no saltees este paso.
