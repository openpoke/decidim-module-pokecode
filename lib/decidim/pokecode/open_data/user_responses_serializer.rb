# frozen_string_literal: true

module Decidim
  module Pokecode
    module OpenData
      class UserResponsesSerializer < Decidim::Surveys::UserResponsesSerializer
        include CoreEventName

        def finalize(serialized_data)
          super.except(:ip_hash)
        end
      end
    end
  end
end
