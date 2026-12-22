# Cómo colaborar

Gracias por ayudar. Un reporte, una prueba o una corrección en la documentación valen tanto como el código.

## Lo que más falta

- Hacer un pago y una reversa en el entorno de pruebas de Dinelco.
- Compartir un aviso real, sin datos personales, para confirmar su formato.
- Probar el pago con token (v3) con una clave que tenga el permiso payment:create.

## Contar una prueba

Abrí un [issue](https://github.com/macsimacsi/dinelco-rails/issues/new/choose) con la plantilla de prueba. **Nunca pegues claves, tokens, datos de tarjetas ni datos de clientes**: los issues son públicos. Si encontrás un problema de seguridad, usá el [reporte privado](https://github.com/macsimacsi/dinelco-rails/security/advisories/new) si está habilitado; si no, abrí un issue que solo pida un contacto, sin detalles.

## Mandar un cambio

1. Hacé un fork y creá una rama.
2. Corré `bundle exec rake test` y `bundle exec rubocop`.
3. Si cambia el comportamiento, sumá un test, una línea en `CHANGELOG.md` y actualizá `docs/`.
4. Citá la fuente de cualquier dato sobre la API de Dinelco. Si no lo verificaste, decilo.

Podés trabajar con un agente de código: las reglas están en [AGENTS.md](AGENTS.md). Revisá y entendé lo que mandás; la responsabilidad del cambio es tuya.

## Agregarte a la lista de colaboradores

En tu mismo pull request sumá tu usuario de GitHub en `contributors`, dentro de `site/site.yml`, y tu foto en la sección "Sumate" del README. Si ayudaste sin mandar código, pedilo en el issue y te agregamos.
