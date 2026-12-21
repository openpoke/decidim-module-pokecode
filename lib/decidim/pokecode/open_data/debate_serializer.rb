# frozen_string_literal: true

module Decidim
  module Pokecode
    module OpenData
      class DebateSerializer < Decidim::Debates::DebateSerializer
        include CoreEventName

        def finalize(serialized_data)
          super.except(:author, :last_comment_by)
        end
      end
    end
  end
end
