---
title: Tips de implementación
description: Decisiones y errores que conviene resolver antes de que aparezcan con un cliente pagando.
---
## Lo más importante

### El aviso no es una prueba de pago

No tiene firma, así que cualquiera podría imitarlo, y no se reintenta, así que puede perderse. Usalo para disparar una consulta y decidí con `session.paid?`. Es la regla que más problemas evita con Dinelco.

### Programá la conciliación desde el primer día

Si tu servidor se reinicia justo cuando llega el aviso, ese pago queda pendiente para siempre. Un job cada tres minutos lo resuelve. Está listo para copiar en [Avisos y consulta](avisos.md).

### Compará monto y referencia

Pasale a `paid?` el monto que guardaste al crear el pago, no el que devuelve Dinelco. Un pago aprobado que no coincide va a revisión.

## Dominio y formulario

### Pedí el alta de tus dominios con tiempo

El iframe solo carga en dominios que Dinelco registra y no acepta `localhost`. Pedí juntos el de producción, el de staging y el del túnel de desarrollo. `www.tienda.com.py` y `tienda.com.py` son orígenes distintos.

### CSP: hacen falta dos directivas

El formulario se carga enviando un `POST` hacia el iframe, así que hay que habilitar `frame_src` y también `form_action`:

```ruby
# config/initializers/content_security_policy.rb
Rails.application.configure do
  config.content_security_policy do |policy|
    dinelco = %w[https://checkout.dinelco.com.py https://test-checkout.dinelco.com.py]
    policy.frame_src :self, *dinelco
    policy.form_action :self, *dinelco
  end
end
```

Si ya tenés una política, sumá solamente estas dos líneas.

### El token dura unos 10 minutos

Creá la sesión cuando el cliente aprieta "Pagar", no al entrar al carrito. Si vuelve más tarde, creá otro intento en vez de mostrar un formulario vencido.

### Un rechazo no cierra la sesión

El cliente puede corregir los datos o probar con otra tarjeta en el mismo formulario. No marques el pedido como fallido con el primer `payment.failed`.

## Rails

### Revisá qué IP ve tu app

Detrás de un CDN, `request.remote_ip` puede ser la IP del CDN y el engine rechazaría todos los avisos con `403`. En [Avisos y consulta](avisos.md) están las dos soluciones.

### Revisá `request.base_url`

`target_origin` tiene que ser exactamente el origen que ve el navegador. Si el proxy termina HTTPS y Rails cree que la petición es `http`, el origen sale mal. Configurá `config.assume_ssl = true` o hacé que el proxy mande `X-Forwarded-Proto`.

### Un servidor de pruebas con `RAILS_ENV=production` cobra de verdad

El inicializador elige producción cuando `Rails.env.production?` es verdadero. Definí el entorno de forma explícita:

```ruby
Dinelco.configure do |config|
  config.environment = ENV.fetch("DINELCO_ENV", "test").to_sym
end
```

El valor es `:test`, no `:staging`.

### Montá el engine antes de las rutas comodín

Si tenés algo como `get "*path"` o un CMS que captura todo, `mount Dinelco::Engine` tiene que ir arriba.

## Cobros y dinero

### Una referencia por intento

Usá algo único y legible, como `PED-42-9f3a1c20`. Te va a servir para buscar el pago junto con soporte de Dinelco.

### No reintentes un cobro con token a ciegas

Después de un timeout consultá con `token_payment` usando la misma referencia. Reintentar sin consultar puede cobrar dos veces.

### Guaraníes enteros

La gema redondea a entero. Si calculás descuentos o impuestos con decimales, redondeá vos primero y guardá ese número, para que `paid?` compare contra lo que realmente se cobró.

### La ventana de reversa es de 24 horas

Si revisás los pedidos a mano, hacelo dentro de ese plazo. Después, la devolución deja de ser una llamada a la API.
