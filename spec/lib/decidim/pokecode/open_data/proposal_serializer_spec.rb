# frozen_string_literal: true

require "spec_helper"

module Decidim::Pokecode::OpenData
  describe ProposalSerializer do
    subject(:serialized) { described_class.new(proposal).run }

    let(:proposal) { create(:proposal, :with_likes) }
    let(:original) { Decidim::Proposals::ProposalSerializer.new(proposal).run }

    it "does not include the author" do
      expect(original[:author][:name]).to be_present
      expect(serialized).not_to have_key(:author)
    end

    it "includes the number of likes without the participants" do
      expect(original[:likes][:user_likes]).to be_present
      expect(serialized[:likes]).to eq(total_count: 5)
    end

    it "keeps the other fields" do
      expect(serialized.except(:likes)).to eq(original.except(:author, :likes))
    end

    it "removes the author after the changes made through the event" do
      callback = ->(_name, data) { data[:serialized_data].merge!(address: "Hidden", author: "Author") }

      ActiveSupport::Notifications.subscribed(callback, "decidim.serialize.proposals.proposal_serializer") do
        expect(serialized).to include(address: "Hidden")
        expect(serialized).not_to have_key(:author)
      end
    end
  end
end
