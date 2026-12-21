# frozen_string_literal: true

require "spec_helper"

describe Decidim::Pokecode::Engine do
  let(:organization) { create(:organization, available_locales: %w(ca es), default_locale: "ca") }

  before { host! organization.host }

  it "uses the organization default on a first visit to /admin" do
    get "/admin"

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :ca))
  end

  it "uses a supported browser language" do
    allow(Decidim::Pokecode).to receive(:force_default_locale_enabled).and_return(false)
    get "/admin", headers: { "Accept-Language" => "es" }

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :es))
  end

  it "ignores the browser language when the default locale is forced" do
    allow(Decidim::Pokecode).to receive(:force_default_locale_enabled).and_return(true)
    get "/admin", headers: { "Accept-Language" => "es" }

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :ca))
  end

  it "uses a string locale" do
    get "/private_downloads/1", params: { locale: "es" }

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :es))
  end

  it "ignores an array locale" do
    get "/private_downloads/1", params: { locale: ["es"] }

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :ca))
  end

  it "keeps the session language when the locale is a hash" do
    get "/admin", params: { locale: "es" }
    get "/admin", params: { locale: { invalid: "ca" } }

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :es))
  end

  it "rejects a locale unavailable on the current host" do
    host! create(:organization, available_locales: %w(es), default_locale: "es").host
    get "/admin", params: { locale: "ca" }

    expect(flash[:alert]).to eq(I18n.t!("devise.failure.unauthenticated", locale: :es))
  end
end
