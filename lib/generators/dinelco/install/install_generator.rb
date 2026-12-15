# frozen_string_literal: true

require "rails/generators"

module Dinelco
  module Generators
    # rails generate dinelco:install
    class InstallGenerator < ::Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      def copy_initializer
        template "dinelco.rb", "config/initializers/dinelco.rb"
      end

      def mount_engine
        route 'mount Dinelco::Engine => "/dinelco"'
      end
    end
  end
end
