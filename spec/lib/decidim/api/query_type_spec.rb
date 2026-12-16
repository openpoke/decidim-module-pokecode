# frozen_string_literal: true

require "spec_helper"
require "decidim/api/test"

module Decidim::Api
  describe QueryType do
    include_context "with a graphql class type"

    let!(:participant) { create(:user, :confirmed, organization: current_organization) }

    describe "moderations" do
      let(:query) { "{ moderations { reports { details user { name } } } }" }
      let(:component) { create(:component, organization: current_organization) }
      let(:moderation) { create(:moderation, :hidden, reportable: create(:dummy_resource, component:)) }

      before { create(:report, moderation:, user: participant, details: "Report details") }

      context "when there is no user" do
        let!(:current_user) { nil }

        it "does not return the reports" do
          expect(response["moderations"]).to eq([])
        end
      end

      context "when the user is a participant" do
        it "does not return the reports" do
          expect(response["moderations"]).to eq([])
        end
      end

      context "when the user is an admin" do
        let!(:current_user) { create(:user, :admin, :confirmed, organization: current_organization) }

        it "returns the reports with their authors" do
          expect(response["moderations"]).to eq([{ "reports" => [{ "details" => "Report details", "user" => { "name" => participant.name } }] }])
        end
      end
    end

    describe "moderatedUsers" do
      let(:query) { "{ moderatedUsers { userId } }" }
      let(:blocked) { create(:user, :blocked, :confirmed, organization: current_organization) }

      before { create(:user_moderation, user: blocked) }

      context "when there is no user" do
        let!(:current_user) { nil }

        it "does not return the blocked participants" do
          expect(response["moderatedUsers"]).to eq([])
        end
      end

      context "when the user is a participant" do
        it "does not return the blocked participants" do
          expect(response["moderatedUsers"]).to eq([])
        end
      end

      context "when the user is an admin" do
        let!(:current_user) { create(:user, :admin, :confirmed, organization: current_organization) }

        it "returns the blocked participants" do
          expect(response["moderatedUsers"]).to eq([{ "userId" => blocked.id.to_s }])
        end
      end

      context "when the user is an admin who has not accepted the admin terms" do
        let!(:current_user) { create(:user, :admin, :confirmed, admin_terms_accepted_at: nil, organization: current_organization) }

        it "does not return the blocked participants" do
          expect(response["moderatedUsers"]).to eq([])
        end
      end
    end

    describe "users" do
      let(:query) { %({ users(filter: { wildcard: "#{participant.nickname}" }) { id } }) }

      context "when there is no user" do
        let!(:current_user) { nil }

        it "does not return the participants" do
          expect(response["users"]).to eq([])
        end
      end

      context "when the user is a participant" do
        it "returns the participants that match the filter" do
          expect(response["users"]).to eq([{ "id" => participant.id.to_s }])
        end
      end
    end

    describe "user" do
      let(:query) { %({ byId: user(id: "#{participant.id}") { id } byNickname: user(nickname: "#{participant.nickname}") { id } }) }

      context "when there is no user" do
        let!(:current_user) { nil }

        it "does not return the participant" do
          expect(response).to eq("byId" => nil, "byNickname" => nil)
        end
      end

      context "when the user is a participant" do
        it "returns the participant" do
          expect(response).to eq("byId" => { "id" => participant.id.to_s }, "byNickname" => { "id" => participant.id.to_s })
        end
      end
    end
  end
end
