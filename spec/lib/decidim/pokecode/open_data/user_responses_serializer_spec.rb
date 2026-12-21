# frozen_string_literal: true

require "spec_helper"

module Decidim::Pokecode::OpenData
  describe UserResponsesSerializer do
    subject(:serialized) { described_class.new(resource).run }

    let(:resource) { create(:response, ip_hash: "an-ip-hash") }
    let(:original) { Decidim::Surveys::UserResponsesSerializer.new(resource).run }

    it "does not include the hash of the IP address" do
      expect(original[:ip_hash]).to be_present
      expect(serialized).not_to have_key(:ip_hash)
    end

    it "keeps the other fields" do
      expect(serialized).to eq(original.except(:ip_hash))
    end
  end
end
