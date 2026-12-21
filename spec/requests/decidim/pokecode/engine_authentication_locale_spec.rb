# frozen_string_literal: true

require "spec_helper"

describe Decidim::Pokecode::Engine do
  let(:organization) { create(:organization, available_locales: %w(ca es), default_locale: "ca") }

  before { host! organization.host }

  it "uses the organization default on a first visit to /admin" do
    get "/admin"
    follow_redirect!

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :ca))
  end

  it "uses the locale in the admin URL" do
    get "/es/admin"

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :es))
  end

  it "uses a string locale on a route without a locale prefix" do
    get "/private_downloads/1", params: { locale: "es" }

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :es))
  end

  it "ignores an array locale on a route without a locale prefix" do
    get "/private_downloads/1", params: { locale: ["es"] }

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :ca))
  end

  it "rejects a locale unavailable on the current host" do
    host! create(:organization, available_locales: %w(es), default_locale: "es").host
    get "/ca/admin"

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :es))
  end
end
