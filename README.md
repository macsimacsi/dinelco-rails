# dinelco-rails

Cobrá con **Dinelco Checkout** (red Bepsa) desde Ruby on Rails: formulario embebido con 3DS, consulta del estado, reversa y tarjetas guardadas.

- Cliente en Ruby puro (`Net::HTTP`). Se puede usar fuera de Rails.
- Engine opcional que recibe los avisos, filtra por IP y llama a tu código para que consultes el estado real.
- Helpers de vista para el formulario de pago y el de catastro, y generador de instalación.
- Tests con Ruby 3.2 a 3.4 y Rails 7.1 a 8.1.

> Proyecto independiente y de código abierto. No es un producto oficial de Dinelco ni tiene su respaldo. Dinelco es una marca de su titular.

## Un proyecto AI-first

La documentación está escrita para que la siga una persona o un agente de código:

- [AGENTS.md](AGENTS.md) tiene las reglas de integración y lo que tiene que decidir una persona.
- [docs/](docs/) es la única fuente. De ahí salen la web, `llms.txt` y `llms-full.txt`, y viaja dentro de la gema.
- Los ejemplos se revisan en CI: sintaxis, métodos del cliente y enlaces.
- Lo que no se verificó está marcado como tal.

Si trabajás con un agente, empezá por [este pedido para copiar](docs/agentes.md).

## Instalación

```ruby
gem "dinelco-rails", github: "macsimacsi/dinelco-rails"
```

```sh
bundle install
bin/rails generate dinelco:install
```

## Cómo se ve

```ruby
# Al apretar "Pagar"
response = Dinelco.client.create_session(
  client_reference_id: payment.reference,
  amount: payment.amount,
  target_origin: request.base_url,
  return_url: order_url(order),
  callback_url: "#{request.base_url}/dinelco/notifications"
)
payment.update!(integrity_token: response["integrityToken"])
```

```erb
<%= dinelco_checkout(@payment.integrity_token, data: { controller: "dinelco" }) %>
```

```ruby
# Lo único que confirma el pago
session = Dinelco.client.session_by_reference(payment.reference)
payment.paid! if session.paid?(amount: payment.amount, reference: payment.reference)
```

El recorrido completo, con modelo, rutas, vistas y JavaScript, está en [Primer pago](docs/inicio-rapido.md).

## Documentación

| Página | Contenido |
|---|---|
| [Primer pago](docs/inicio-rapido.md) | De cero a un pago de prueba, archivo por archivo |
| [Avisos y consulta](docs/avisos.md) | Por qué un aviso de Dinelco no alcanza para dar un pago por bueno y cómo conciliar los pendientes |
| [Tarjetas guardadas](docs/tarjetas.md) | Catastrar una tarjeta y cobrar con un toque, con cuidado de no cobrar dos veces |
| [Reversas](docs/reversas.md) | Devolver un pago completo dentro de las 24 horas y confirmar que se hizo |
| [Tips de implementación](docs/tips.md) | Errores que conviene resolver antes de cobrar |
| [Pruebas](docs/pruebas.md) | Tests listos para copiar |
| [Pasar a producción](docs/produccion.md) | Lista de control |
| [Errores frecuentes](docs/errores.md) | Del síntoma a la causa |
| [Referencia](docs/referencia.md) | Métodos, parámetros y configuración |

## Estado

- **Sin probar contra Dinelco.** Los tests usan respuestas simuladas. Falta verificar la forma exacta de los avisos y el pago con token (v3).
- **Documentación de Dinelco no pública.** La entregan al comercio en el alta; esta gema se armó con lo que describen integraciones públicas.
- **Sin publicar en RubyGems.** Se instala desde GitHub.

## Sumate

Lo que más ayuda hoy es probar la gema en un entorno de pruebas real y [contar qué pasó](https://github.com/macsimacsi/dinelco-rails/issues/new/choose). No hace falta escribir código. En [CONTRIBUTING.md](CONTRIBUTING.md) está la lista de lo que falta y cómo agregarte acá:

<a href="https://github.com/macsimacsi"><img src="https://github.com/macsimacsi.png?size=96" width="48" height="48" alt="macsimacsi"></a>

## Desarrollo

```sh
bundle install
bundle exec rake test
bundle exec rubocop
bundle exec ruby site/build.rb # genera la web en _site/
```
