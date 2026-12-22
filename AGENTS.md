# AGENTS.md

Instrucciones para agentes de código. dinelco-rails es una gema de Ruby on Rails para cobrar con Dinelco Checkout en Paraguay. No es un producto oficial de Dinelco.

## Si estás integrando la gema en una app

Leé en este orden: [inicio-rapido](docs/inicio-rapido.md), [avisos](docs/avisos.md), [tips](docs/tips.md). Para nombres y parámetros exactos, [referencia](docs/referencia.md). Todo está también dentro de la gema instalada: `bundle show dinelco-rails`.

### Reglas

- Marcá un pedido como pagado solo con `session.paid?(amount:, reference:)` después de una consulta. Ni el aviso ni el evento `payment.success` del navegador prueban el pago.
- Los avisos no están firmados y no se reintentan. En `on_notification` encolá un job que consulte.
- Programá **siempre** un job que consulte los pagos pendientes cada pocos minutos.
- Usá una `client_reference_id` única por intento de pago.
- Pasale a `paid?` el monto guardado en tu base, no el que devuelve Dinelco.
- Un `payment.failed` no cierra la sesión: el cliente puede reintentar en el mismo formulario.
- Si la app tiene CSP, agregá el servidor de Dinelco a `frame_src` **y** a `form_action`.
- Ante `Dinelco::ConnectionError` en `pay_with_token`, consultá con `token_payment` antes de volver a cobrar.
- El formulario no carga en `localhost`. No intentes arreglarlo en el código: hace falta un dominio registrado por Dinelco.
- Los entornos son `:test` y `:production`.

### Sin verificar o sin implementar

- La gema se probó con respuestas simuladas, no contra los servidores de Dinelco.
- La documentación de Dinelco no es pública. No completes huecos de memoria: preguntá.
- La forma exacta de los avisos y el pago con token (API v3) no se verificaron con casos reales.
- Las IPs de los avisos son las que Dinelco informó en noviembre de 2026 y pueden cambiar.

Si la tarea depende de uno de estos puntos, decíselo a la persona. No lo des por resuelto.

### Lo decide una persona

Cargar claves, usar el entorno de producción, reversar pagos reales y desactivar `verify_notification_ip`. No escribas claves en el código, en los tests ni en los logs. No llames a los servidores de Dinelco para probar: usá los ejemplos de [pruebas](docs/pruebas.md).

## Si estás cambiando la gema

```sh
bundle install
bundle exec rake test       # incluye los tests de la documentación
bundle exec rubocop
bundle exec ruby site/build.rb  # genera la web en _site/
```

- `client.rb`: una operación por método, sin reglas de negocio.
- `session.rb`: estados y `paid?`. No aflojes ninguna de sus condiciones.
- `notification.rb` y `app/controllers/dinelco/notifications_controller.rb`: filtro por IP y entrega del aviso.
- `checkout_helper.rb`: iframe y formulario oculto.

- Sin dependencias HTTP: el cliente usa `Net::HTTP`.
- La gema no toca la base ni decide qué es un pedido. Eso es de la app.
- Las otras gemas de la familia no comparten código a propósito. No agregues un núcleo común.
- Un cambio de comportamiento necesita test, una línea en `CHANGELOG.md` y la página de `docs/` que corresponda.
- Citá la fuente de cualquier dato nuevo sobre la API de Dinelco. Si no se verificó, escribilo así.

## Documentación

- `docs/*.md` es la única fuente. La web, `llms.txt` y `llms-full.txt` se generan; no los edites.
- Las páginas nuevas necesitan `title` y `description`, y un lugar en `nav` de `site/site.yml`.
- `test/docs_test.rb` revisa la sintaxis de los bloques Ruby, que los métodos existan y los enlaces internos.
- Escribí en español rioplatense, con voseo. No prometas soporte oficial ni inventes usuarios, métricas o testimonios.
