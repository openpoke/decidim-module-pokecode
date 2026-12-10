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

  context "when hardening is disabled" do
    it "retains Decidim's user and moderation manifests" do
      output, status = Open3.capture2e(
        { "DISABLE_OPEN_DATA_HARDENING" => "true" },
        RbConfig.ruby, "-r", Rails.root.join("config/environment").to_s, "-e", <<~'RUBY'
          names = Decidim.open_data_manifests.map(&:name)
          missing = %i[users moderated_users moderations] - names
          abort "Missing open data manifests: #{'#{missing.join(", ")}'}" unless missing.empty?
        RUBY
      )

      expect(status.success?).to be(true), output
    end
  end
end
