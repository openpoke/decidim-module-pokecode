# frozen_string_literal: true

module Decidim
  module Pokecode
    module OpenData
      # Publishes the event of the Decidim serializer, so the changes that other modules make through it are kept
      module CoreEventName
        def event_name
          self.class.superclass.new(resource).event_name
        end
      end
    end
  end
end
