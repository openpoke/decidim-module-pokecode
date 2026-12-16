# frozen_string_literal: true

require "spec_helper"
require "open3"

describe Decidim::Pokecode::Engine do
  it "exports only the taxonomy manifest by default" do
    expect(Decidim.open_data_manifests).to contain_exactly(
      have_attributes(
        name: :taxonomies,
        serializer: Decidim::Exporters::OpenDataTaxonomySerializer,
        include_in_open_data: true
      )
    )
  end

  describe "the open data exports of the components" do
    let(:manifests) { Decidim.component_manifests.flat_map(&:export_manifests).index_by(&:name) }

    it "uses the serializers without personal data" do
      expect(manifests.transform_values(&:open_data_serializer)).to include(
        proposals: Decidim::Pokecode::OpenData::ProposalSerializer,
        proposal_comments: Decidim::Pokecode::OpenData::CommentSerializer,
        debates: Decidim::Pokecode::OpenData::DebateSerializer,
        debate_comments: Decidim::Pokecode::OpenData::CommentSerializer,
        meetings: Decidim::Pokecode::OpenData::MeetingSerializer,
        meeting_comments: Decidim::Pokecode::OpenData::CommentSerializer,
        posts: Decidim::Pokecode::OpenData::PostSerializer,
        post_comments: Decidim::Pokecode::OpenData::CommentSerializer,
        result_comments: Decidim::Pokecode::OpenData::CommentSerializer,
        published_survey_user_responses: Decidim::Pokecode::OpenData::UserResponsesSerializer
      )
    end

    it "keeps the events of the Decidim serializers" do
      Decidim::Pokecode.open_data_serializers.each do |original, serializer|
        expect(serializer.constantize.new(nil).event_name).to eq(original.constantize.new(nil).event_name)
      end
    end

    it "keeps the serializers of the admin exports" do
      expect(manifests[:proposals].serializer).to eq(Decidim::Proposals::ProposalSerializer)
      expect(manifests[:proposal_comments].serializer).to eq(Decidim::Comments::CommentSerializer)
    end

    # A new export has to be checked for personal data before adding it here
    it "includes only the known exports" do
      spaces = Decidim.participatory_space_manifests.flat_map(&:export_manifests)
      exports = (manifests.values + spaces).select(&:include_in_open_data?).map { |manifest| manifest.name.to_s }

      expect(exports).to match_array(
        %w(results result_comments posts post_comments projects debates debate_comments meetings meeting_comments pages
           proposals proposal_comments published_survey_user_responses participatory_processes assemblies initiatives)
      )
    end

    it "does not change the exports without columns to remove" do
      expect(manifests.slice(:projects, :results, :pages).values.map(&:open_data_serializer)).to all(be_nil)
    end
  end

  context "when hardening is disabled" do
    it "retains Decidim's user and moderation manifests and the serializers of the components" do
      output, status = Open3.capture2e(
        { "DISABLE_OPEN_DATA_HARDENING" => "true" },
        RbConfig.ruby, "-r", Rails.root.join("config/environment").to_s, "-e", <<~'RUBY'
          names = Decidim.open_data_manifests.map(&:name)
          missing = %i[users moderated_users moderations] - names
          abort "Missing open data manifests: #{'#{missing.join(", ")}'}" unless missing.empty?

          proposals = Decidim.find_component_manifest(:proposals).export_manifests.find { |manifest| manifest.name == :proposals }
          abort "Unexpected open data serializer for proposals" unless proposals.open_data_serializer.nil?
          abort "Unexpected override of the open data controller" if Decidim::OpenDataController.include?(Decidim::Pokecode::OpenDataControllerOverride)
          abort "Unexpected override of the open data exporter" if Decidim::OpenDataExporter.include?(Decidim::Pokecode::OpenDataExporterOverride)
          abort "Unexpected override of the API" if Decidim::Api::QueryType.include?(Decidim::Pokecode::ApiQueryOverride)

          data = { serialized_data: { authors: "authors" } }
          ActiveSupport::Notifications.publish("decidim.serialize.initiatives.open_data_initiative_serializer", data)
          abort "Unexpected removal of the authors of the initiatives" if data[:serialized_data].empty?
        RUBY
      )

      expect(status.success?).to be(true), output
    end
  end
end
