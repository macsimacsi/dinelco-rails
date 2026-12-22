# Changelog

## 0.1.0 (sin publicar)

- Cliente de Dinelco Checkout: crear sesión, consultar por id o referencia, reversa.
- Catastro de tarjetas embebido y pago con token (API v3).
- `Dinelco::Session#paid?` que exige APPROVED, PYG, monto exacto y referencia.
- Rails engine con `POST /dinelco/notifications` filtrado por IP de Dinelco.
- Helpers `dinelco_checkout` y `dinelco_registry`; generador `rails g dinelco:install`.
- Documentación AI-first: guías en `docs/`, `AGENTS.md`, `llms.txt` y web generada desde la misma fuente.
