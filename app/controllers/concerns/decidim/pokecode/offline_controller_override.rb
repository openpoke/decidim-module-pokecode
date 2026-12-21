# frozen_string_literal: true

module Decidim
  module Pokecode
    module OfflineControllerOverride
      extend ActiveSupport::Concern

      included do
        # The service worker requests this page without cookies, so it has to work without signing in
        skip_before_action :ensure_authenticated!
      end
    end
  end
end
