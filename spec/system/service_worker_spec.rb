# frozen_string_literal: true

require "spec_helper"

describe "ServiceWorker" do
  let!(:organization) { create(:organization, :secure_context) }
  let(:user) { create(:user, :confirmed, organization:) }
  let(:offline_page) { page.evaluate_async_script("caches.match('/offline').then((response) => response.text()).then(arguments[0])") }

  before { switch_to_secure_context_host }

  # The service worker and its caches are kept in the browser between examples
  after do
    page.driver.browser.execute_cdp("Storage.clearDataForOrigin", origin: page.evaluate_script("location.origin"), storageTypes: "service_workers,cache_storage")
  end

  it "does not cache the private pages" do
    visit_with_service_worker decidim.new_user_session_path
    expect(page).to have_css("#session_new_user")
    visit decidim.pages_path

    expect_cached_pages(["/en/pages"])
  end

  it "does not cache the files opened in the browser" do
    visit_with_service_worker Rails.application.routes.url_helpers.rails_blob_path(create(:blob, :image), only_path: true)
    expect(page).to have_css("img")
    visit decidim.pages_path

    expect_cached_pages(["/en/pages"])
  end

  [
    ["POST", "/en/users/sign_in"],
    ["PUT", "/en/users/password"],
    ["GET", "/users/auth/facebook/callback"],
    ["GET", "/en/users/confirmation"],
    ["DELETE", "/en/users/sign_out"],
    ["DELETE", "/en/account"]
  ].each do |method, path|
    it "removes the cached pages after a #{method} request to #{path}" do
      visit_with_service_worker decidim.pages_path
      expect_cached_pages(["/en/pages"])

      page.execute_script("fetch(arguments[0], { method: arguments[1] })", path, method)
      expect_cached_pages([])
    end
  end

  it "removes the pages cached as a visitor and does not cache new ones after signing in" do
    visit_with_service_worker decidim.pages_path
    expect_cached_pages(["/en/pages"])

    login_as user, scope: :user
    visit decidim.root_path
    expect(page).to have_css("#trigger-dropdown-account")
    expect_cached_pages([])
  end

  it "removes the pages cached by a previous version when it is activated" do
    visit_with_service_worker decidim.pages_path
    expect_cached_pages(["/en/pages"])

    page.evaluate_async_script("navigator.serviceWorker.ready.then((registration) => registration.unregister()).then(arguments[0])")
    visit_with_service_worker decidim.new_user_session_path
    expect_cached_pages([])
  end

  it "caches the offline page without the data of the signed in participant" do
    login_as user, scope: :user
    visit_with_service_worker decidim.root_path

    expect(page).to have_css("#trigger-dropdown-account")
    expect(offline_page).to include('id="offline-fallback-html"')
    expect(offline_page).not_to include("trigger-dropdown-account")
  end

  context "when the organization requires signing in" do
    let!(:organization) { create(:organization, :secure_context, force_users_to_authenticate_before_access_organization: true) }

    it "caches the offline page instead of the redirection to the sign in page" do
      visit_with_service_worker decidim.root_path

      expect(page).to have_current_path("/en/users/sign_in")
      expect(offline_page).to include('id="offline-fallback-html"')
    end
  end

  # The service worker is installed in the first visit and only handles the next ones
  def visit_with_service_worker(path)
    visit decidim.root_path
    page.evaluate_async_script("navigator.serviceWorker.ready.then(() => arguments[0]())")
    visit path
  end

  # The service worker changes the cache after the page is loaded
  def expect_cached_pages(paths)
    page.document.synchronize(Capybara.default_max_wait_time, errors: [RSpec::Expectations::ExpectationNotMetError]) do
      cached_pages = page.evaluate_async_script(<<~JS)
        const done = arguments[0];
        caches.open("pages").then((cache) => cache.keys()).then((keys) => done(keys.map(({ url }) => new URL(url).pathname)));
      JS
      expect(cached_pages).to match_array(paths)
    end
  end
end
