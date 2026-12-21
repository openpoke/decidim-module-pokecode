# frozen_string_literal: true

require "spec_helper"

describe Decidim::Initiatives::OpenDataInitiativeSerializer do
  subject(:serializer) { described_class.new(initiative) }

  let(:initiative) { create(:initiative) }

  it "does not include the authors in the open data export" do
    expect(serializer.serialize[:authors][:name]).to be_present
    expect(serializer.run).to eq(serializer.serialize.except(:authors))
  end
end
