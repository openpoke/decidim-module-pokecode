# frozen_string_literal: true

require "spec_helper"

module Decidim::Pokecode::OpenData
  describe DebateSerializer do
    subject(:serialized) { described_class.new(resource).run }

    let(:resource) { create(:debate, :participant_author) }
    let(:original) { Decidim::Debates::DebateSerializer.new(resource).run }

    before { create(:comment, commentable: resource) }

    it "does not include the author" do
      expect(original[:author]).to be_present
      expect(serialized).not_to have_key(:author)
    end

    it "does not include the participant who commented last" do
      expect(original[:last_comment_by]).to be_present
      expect(serialized).not_to have_key(:last_comment_by)
    end

    it "keeps the other fields" do
      expect(serialized).to eq(original.except(:author, :last_comment_by))
    end
  end
end
