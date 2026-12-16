# frozen_string_literal: true

module Decidim
  module Pokecode
    module OpenDataControllerOverride
      extend ActiveSupport::Concern

      included do
        before_action :ensure_open_data_resource, only: :download # rubocop:disable Rails/LexicallyScopedActionFilter
      end

      private

      # Decidim serves any generated file that matches the requested name and schedules
      # an export that fails when the resource is not exported as open data.
      def ensure_open_data_resource
        return if params[:resource].nil?

        manifests = open_data_core_manifests + open_data_component_manifests + open_data_participatory_space_manifests
        raise ActionController::RoutingError, "Not Found" if manifests.none? { |manifest| manifest.name.to_s == params[:resource] }
      end
    end
  end
end
