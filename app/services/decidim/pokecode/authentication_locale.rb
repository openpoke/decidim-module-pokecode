# frozen_string_literal: true

module Decidim
  module Pokecode
    class AuthenticationLocale
      include AbstractController::Callbacks
      include AbstractController::Helpers
      include Decidim::LocaleSwitcher

      def self.for(request)
        resolver = Decidim::Pokecode.force_default_locale_enabled ? ForcedDefault : self
        resolver.new(request).resolve
      end

      def initialize(request)
        @request = request
      end

      def resolve
        locale = detect_locale
        available_locales.include?(locale) ? locale : default_locale
      end

      private

      attr_reader :request

      delegate :session, to: :request

      def current_organization
        request.env["decidim.current_organization"]
      end

      # Authentication has already failed. Do not retry it during locale detection.
      def current_user
        nil
      end

      def params
        locale = request.parameters[:locale]
        locale.is_a?(String) ? { locale: locale } : {}
      end

      class ForcedDefault < AuthenticationLocale
        include Decidim::Pokecode::ForceDefaultLocale
      end
    end
  end
end
