# frozen_string_literal: true

require "spec_helper"
require Decidim::Pokecode::Engine.root.join("db/data/20261216120000_purge_open_data_files")

describe PurgeOpenDataFiles do
  subject(:migrate) { described_class.new.up }

  let(:organization) { create(:organization) }

  before { organization.open_data_files.attach(io: StringIO.new("zip"), filename: organization.open_data_file_path) }

  it "is one of the data migrations of the application" do
    expect(DataMigrate::DataMigrator.migrations(DataMigrate.config.data_migrations_path).map(&:name)).to include("PurgeOpenDataFiles")
  end

  it "removes the open data files" do
    expect { migrate }.to output(/1 open data files removed/).to_stdout
    expect(organization.reload.open_data_files).to be_empty
  end

  context "when the storage fails" do
    before { allow(ActiveStorage::Blob.service).to receive(:delete).and_raise(StandardError, "storage error") }

    it "keeps the file and shows how to remove it without stopping the deployment" do
      expect { migrate }.to output(/storage error.+pokecode:open_data:purge/m).to_stdout
      expect(organization.reload.open_data_files).to be_present
    end
  end

  context "when the open data hardening is disabled" do
    before { allow(Decidim::Pokecode).to receive(:open_data_hardening_enabled).and_return(false) }

    it "keeps the files" do
      migrate

      expect(organization.reload.open_data_files).to be_present
    end
  end
end
