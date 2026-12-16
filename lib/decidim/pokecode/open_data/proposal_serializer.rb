# frozen_string_literal: true

module Decidim
  module Pokecode
    module OpenData
      class ProposalSerializer < Decidim::Proposals::ProposalSerializer
        include CoreEventName

        def finalize(serialized_data)
          data = super.except(:author)
          data[:likes]&.delete(:user_likes)
          data
        end
      end
    end
  end
end
