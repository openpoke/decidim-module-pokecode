# frozen_string_literal: true

require "spec_helper"

describe "rake decidim:upgrade", type: :task do
  it "checks the service worker of the application" do
    expect(task.prerequisites).to include("pokecode:check_service_worker")
  end
end
