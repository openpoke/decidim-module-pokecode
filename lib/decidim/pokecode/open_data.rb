# frozen_string_literal: true

module Decidim
  module Pokecode
    module OpenData
      # Autoloaded because the parent classes belong to modules that may not be installed
      autoload :CoreEventName, "decidim/pokecode/open_data/core_event_name"
      autoload :ProposalSerializer, "decidim/pokecode/open_data/proposal_serializer"
      autoload :CommentSerializer, "decidim/pokecode/open_data/comment_serializer"
      autoload :DebateSerializer, "decidim/pokecode/open_data/debate_serializer"
      autoload :MeetingSerializer, "decidim/pokecode/open_data/meeting_serializer"
      autoload :PostSerializer, "decidim/pokecode/open_data/post_serializer"
      autoload :UserResponsesSerializer, "decidim/pokecode/open_data/user_responses_serializer"

      # Removes the generated files of all the organizations.
      #
      # Returns an Array with the names of the removed files and another one with [filename, error] for the ones that failed.
      def self.purge_files
        # The attachment was called open_data_file until Decidim 0.29
        attachments = ActiveStorage::Attachment.where(record_type: "Decidim::Organization", name: %w(open_data_file open_data_files)).includes(:blob)

        results = attachments.find_each.map do |attachment|
          filename = attachment.filename.to_s
          # The transaction keeps the record when the storage fails, so the file can be removed in the next run
          ActiveRecord::Base.transaction(requires_new: true) { attachment.purge }
          [filename, nil]
        rescue StandardError => e
          [filename, e.message]
        end

        removed, failed = results.partition { |_, error| error.nil? }
        [removed.map(&:first), failed]
      end
    end
  end
end
