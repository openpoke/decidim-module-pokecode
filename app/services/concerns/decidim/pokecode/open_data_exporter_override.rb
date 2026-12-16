# frozen_string_literal: true

module Decidim
  module Pokecode
    module OpenDataExporterOverride
      private

      def data_for_resource(resource)
        without_mentions(super)
      end

      def add_file_to_output(output, file_name, string)
        super(output, file_name, without_mentions(string))
      end

      # Decidim stores a mention as the global ID of the participant (gid://app/Decidim::User/1)
      def without_mentions(content)
        content.gsub(Decidim::ContentRenderers::UserRenderer::GLOBAL_ID_REGEX, "[participant]")
      end
    end
  end
end
