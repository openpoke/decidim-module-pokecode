# frozen_string_literal: true

require "spec_helper"

describe "rake pokecode:check_service_worker", type: :task do
  let(:root) { Pathname.new(Dir.mktmpdir) }

  before { allow(Rails).to receive(:root).and_return(root) }

  after { FileUtils.rm_rf(root) }

  it "does not show anything when the application uses the service worker of the module" do
    task.execute

    expect($stdout.string).to be_empty
  end

  it "warns when the application has its own service worker" do
    file = root.join("app/packs/src/decidim/sw/sw.js")
    FileUtils.mkdir_p(file.dirname)
    FileUtils.touch(file)

    task.execute

    expect($stdout.string).to include("app/packs/src/decidim/sw/sw.js")
  end
end
