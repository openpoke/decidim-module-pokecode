# frozen_string_literal: true

module Decidim
  module Pokecode
    module ApiQueryOverride
      # The reports include the name of the participant who sent them
      def moderations
        return [] unless allowed_to?(:read, :moderate_users, object, context, scope: :admin)

        super
      end

      def moderated_users
        return [] unless allowed_to?(:read, :moderate_users, object, context, scope: :admin)

        super
      end

      # The signed in participants need it to mention others
      def users(**)
        return [] unless context[:current_user]

        super
      end

      def user(**)
        return unless context[:current_user]

        super
      end
    end
  end
end
