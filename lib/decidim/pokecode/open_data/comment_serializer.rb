# frozen_string_literal: true

module Decidim
  module Pokecode
    module OpenData
      class CommentSerializer < Decidim::Comments::CommentSerializer
        include CoreEventName

        def finalize(serialized_data)
          super.except(:author)
        end
      end
    end
  end
end
