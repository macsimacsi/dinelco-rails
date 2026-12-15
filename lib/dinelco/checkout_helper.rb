# frozen_string_literal: true

module Dinelco
  # Helpers de vista para el checkout embebido. Dibujan el iframe y el formulario
  # oculto que lo carga (POST con el integrityToken en el campo "JWT").
  # Hace falta un poco de JS para enviar el formulario y escuchar los eventos: ver README.
  #
  #   <%= dinelco_checkout(@checkout["integrityToken"], data: { controller: "dinelco" }) %>
  module CheckoutHelper
    def dinelco_checkout(integrity_token, **wrapper_options)
      dinelco_frame(integrity_token, name: "dinelcoCheckout", form_id: "checkoutForm",
                                     action: Dinelco.configuration.checkout_validate_url, **wrapper_options)
    end

    def dinelco_registry(integrity_token, **wrapper_options)
      dinelco_frame(integrity_token, name: "dinelcoRegistry", form_id: "registryForm",
                                     action: Dinelco.configuration.registry_validate_url, **wrapper_options)
    end

    private

    def dinelco_frame(token, name:, form_id:, action:, **wrapper_options)
      wrapper = { data: { dinelco_origin: Dinelco.configuration.base_url } }.deep_merge(wrapper_options)
      tag.div(**wrapper) do
        safe_join([
                    tag.iframe(name: name, id: name, title: "Dinelco",
                               style: "width: 100%; height: 680px; border: 0;"),
                    tag.form(id: form_id, action: action, method: "post", target: name, hidden: true,
                             data: { dinelco_target: "form" }) do
                      tag.input(type: "hidden", name: "JWT", value: token)
                    end
                  ])
      end
    end
  end
end
