# frozen_string_literal: true

require "spec_helper"

module Decidim
  describe OpenDataController do
    routes { Decidim::Core::Engine.routes }

    let(:organization) { create(:organization) }

    before { request.env["decidim.current_organization"] = organization }

    describe "GET download" do
      it "schedules the export of all the resources" do
        expect { get :download, params: { locale: "en" } }.to have_enqueued_job(OpenDataJob).with(organization, nil)
      end

      %w(proposals participatory_processes).each do |resource|
        it "schedules the export of #{resource}" do
          expect { get :download, params: { locale: "en", resource: } }.to have_enqueued_job(OpenDataJob).with(organization, resource)
        end
      end

      it "serves the generated file of a resource exported as open data" do
        organization.open_data_files.attach(io: StringIO.new("id;name"), filename: organization.open_data_file_path("taxonomies"))

        get :download, params: { locale: "en", resource: "taxonomies" }

        expect(response).to have_http_status(:ok)
        expect(response.body).to eq("id;name")
      end

      it "does not schedule any export when the resource is empty" do
        expect { get :download, params: { locale: "en", resource: "" } }
          .to raise_error(ActionController::RoutingError)
          .and have_enqueued_job(OpenDataJob).exactly(0).times
      end

      %w(users moderated_users moderations unknown).each do |resource|
        context "when the resource is #{resource}" do
          it "does not schedule any export" do
            expect { get :download, params: { locale: "en", resource: } }
              .to raise_error(ActionController::RoutingError)
              .and have_enqueued_job(OpenDataJob).exactly(0).times
          end

          it "does not serve a file generated in the past" do
            organization.open_data_files.attach(io: StringIO.new("id;name"), filename: organization.open_data_file_path(resource))

            expect { get :download, params: { locale: "en", resource: } }.to raise_error(ActionController::RoutingError)
          end
        end
      end
    end
  end
end
