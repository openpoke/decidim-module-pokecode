# frozen_string_literal: true

require "spec_helper"

module Decidim::Pokecode::OpenData
  describe PostSerializer do
    subject(:serialized) { described_class.new(resource).run }

    let(:resource) { create(:post) }
    let(:original) { Decidim::Blogs::PostSerializer.new(resource).run }

    it "does not include the author" do
      expect(original[:author]).to be_present
      expect(serialized).not_to have_key(:author)
    end

    it "keeps the other fields" do
      expect(serialized).to eq(original.except(:author))
    end
  end
end
