# frozen_string_literal: true

module Decidim
  module Pokecode
    module OpenData
      class MeetingSerializer < Decidim::Meetings::MeetingSerializer
        include CoreEventName

        def finalize(serialized_data)
          super.except(:author)
        end
      end
    end
  end
end
