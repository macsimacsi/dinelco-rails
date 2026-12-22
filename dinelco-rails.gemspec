# frozen_string_literal: true

require_relative "lib/dinelco/version"

Gem::Specification.new do |spec|
  spec.name = "dinelco-rails"
  spec.version = Dinelco::VERSION
  spec.authors = ["Maxi"]
  spec.summary = "Integración de Dinelco Checkout para Ruby on Rails"
  spec.description = "Cliente de Dinelco Checkout (sesiones de pago embebidas, consulta, reversa, catastro " \
                     "de tarjetas y pago con token) con un Rails engine para recibir los avisos."
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1"

  spec.homepage = "https://macsimacsi.github.io/dinelco-rails/"
  spec.metadata["source_code_uri"] = "https://github.com/macsimacsi/dinelco-rails"
  spec.metadata["documentation_uri"] = "https://macsimacsi.github.io/dinelco-rails/docs/inicio-rapido.html"
  spec.metadata["changelog_uri"] = "https://github.com/macsimacsi/dinelco-rails/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*", "app/**/*", "config/**/*", "docs/**/*", "README.md", "AGENTS.md",
                   "LICENSE", "CHANGELOG.md"]
  spec.require_paths = ["lib"]
end
