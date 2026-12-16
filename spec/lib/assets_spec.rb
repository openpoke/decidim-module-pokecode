# frozen_string_literal: true

require "spec_helper"

describe "Assets configuration", type: :view do
  let(:paths) do
    # Loads the assets configuration of all the gems
    Decidim::Shakapacker.configuration.configuration_file
    Decidim::Shakapacker.configuration.additional_paths
  end
  let(:service_worker) { paths.map { |path| File.join(path, "src/decidim/sw/sw.js") }.find { |file| File.exist?(file) } }

  it "gives precedence to the service worker of this module" do
    expect(service_worker).to eq(Decidim::Pokecode::Engine.root.join("app/packs/src/decidim/sw/sw.js").to_s)
  end
end
