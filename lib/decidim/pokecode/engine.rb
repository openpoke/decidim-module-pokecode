# frozen_string_literal: true

module Decidim
  module Pokecode
    # This is the engine that runs on the public interface of Pokecode.
    class Engine < ::Rails::Engine
      isolate_namespace Decidim::Pokecode

      initializer "decidim_pokecode.authentication_locale" do
        # On a first visit to /admin, the route constraint can reject a logged-out
        # visitor before LocaleSwitcher sets session[:user_locale]. Decidim’s Devise
        # failure app then falls back to English even if the organization disables it.
        # TODO: Remove this initializer once upstream uses the organization-approved
        # route locale for authentication failures without a session locale.
        Warden::Manager.before_failure do |env, options|
          next unless options[:scope] == :user && env["decidim.current_organization"]

          request = ActionDispatch::Request.new(env)
          # The detector calls to_sym on the locale, which can be an array or hash in the query string.
          request.parameters.delete(:locale) unless request.parameters[:locale].is_a?(String)
          request.session[:user_locale] = Decidim::LocaleRouterDetector.new(request, request.parameters).locale
        end
      end

      config.to_prepare do
        # TODO: remove when fixes upstream
        Decidim::Notification.include(Decidim::Pokecode::NotificationOverride)
        Rails.logger.info "[Decidim::Pokecode] Notification override applied."

        Decidim::OfflineController.include(Decidim::Pokecode::OfflineControllerOverride)
        Rails.logger.info "[Decidim::Pokecode] Offline page override applied."

        if Decidim::Pokecode.analytics_enabled
          Decidim::ApplicationController.include(Decidim::Pokecode::NeedsAnalyticsCspDirectives)
          Decidim::Admin::ApplicationController.include(Decidim::Pokecode::NeedsAnalyticsCspDirectives)
          Rails.logger.info "[Decidim::Pokecode] Analytics override enabled."
        else
          Rails.logger.info "[Decidim::Pokecode] Analytics override disabled."
        end

        if Decidim::Pokecode.active_storage_s3_urls.present?
          Decidim::ApplicationController.include(Decidim::Pokecode::NeedsStorageCspDirectives)
          Decidim::Admin::ApplicationController.include(Decidim::Pokecode::NeedsStorageCspDirectives)
          Rails.logger.info "[Decidim::Pokecode] Active Storage S3 CSP directives override enabled."
        else
          Rails.logger.info "[Decidim::Pokecode] Active Storage S3 CSP directives override disabled."
        end

        if Decidim::Pokecode.aws_cdn_host.present?
          Aws::S3::Object.include(Decidim::Pokecode::S3ObjectOverride)
          Rails.logger.info "[Decidim::Pokecode] Active Storage CDN override enabled."
        else
          Rails.logger.info "[Decidim::Pokecode] Active Storage CDN override disabled."
        end

        if Decidim::Pokecode.solid_queue_enabled
          Decidim::ApplicationJob.include(Decidim::Pokecode::JobRetries)
          ActionMailer::MailDeliveryJob.include(Decidim::Pokecode::JobRetries)
          Rails.logger.info "[Decidim::Pokecode] Job retries for Solid Queue enabled."
        else
          Rails.logger.info "[Decidim::Pokecode] Job retries for Solid Queue disabled."
        end

        # Register deface overrides for admin dashboard warnings
        if Decidim::Pokecode.allowed_recipients_list.any?
          Deface::Override.new(:virtual_path => "decidim/admin/dashboard/show",
                               :name => "add-staging-warning",
                               :insert_before => "div.content",
                               :partial => "decidim/pokecode/admin/staging_warning")
          Rails.logger.info "[Decidim::Pokecode] Staging warning deface override registered."
        end

        if Decidim::Pokecode.disable_invitations
          Deface::Override.new(:virtual_path => "decidim/admin/dashboard/show",
                               :name => "add-invitations-disabled-warning",
                               :insert_before => "div.content",
                               :partial => "decidim/pokecode/admin/invitations_disabled_warning")
          Rails.logger.info "[Decidim::Pokecode] Invitations disabled warning deface override registered."
        end

        Rails.application.config.to_prepare do
          if Decidim::Pokecode.allowed_recipients_list.any?
            unless ActionMailer::Base.try(:delivery_interceptors)&.include?(Decidim::Pokecode::AllowedRecipientsMailInterceptor)
              ActionMailer::Base.register_interceptor(Decidim::Pokecode::AllowedRecipientsMailInterceptor)
            end
            Rails.logger.info "[Decidim::Pokecode] Allowed recipients mail interceptor enabled. Allowed recipients: #{Decidim::Pokecode.allowed_recipients_list.join(", ")}"
          else
            Rails.logger.info "[Decidim::Pokecode] Allowed recipients mail interceptor disabled."
          end

          if Decidim::Pokecode.disable_invitations
            unless ActionMailer::Base.try(:delivery_interceptors)&.include?(Decidim::Pokecode::DisableInvitationsMailInterceptor)
              ActionMailer::Base.register_interceptor(Decidim::Pokecode::DisableInvitationsMailInterceptor)
            end
            Rails.logger.info "[Decidim::Pokecode] Invitations disabled via mail interceptor."
          else
            Rails.logger.info "[Decidim::Pokecode] Invitations not disabled via mail interceptor."
          end
        end

        if Decidim::Pokecode.open_data_hardening_enabled
          Decidim.component_manifests.flat_map(&:export_manifests).select(&:include_in_open_data?).each do |manifest|
            serializer = Decidim::Pokecode.open_data_serializers[manifest.serializer.name]
            manifest.open_data_serializer(serializer.constantize) if serializer
          end
          Decidim::OpenDataController.include(Decidim::Pokecode::OpenDataControllerOverride)
          Decidim::OpenDataExporter.prepend(Decidim::Pokecode::OpenDataExporterOverride)
          Decidim::Api::QueryType.prepend(Decidim::Pokecode::ApiQueryOverride)
          Rails.logger.info "[Decidim::Pokecode] Open data and API hardening enabled."
        else
          Rails.logger.info "[Decidim::Pokecode] Open data and API hardening disabled."
        end

        if Decidim::Pokecode.force_default_locale_enabled
          Decidim::ApplicationController.include(Decidim::Pokecode::ForceDefaultLocale)
          Decidim::Admin::ApplicationController.include(Decidim::Pokecode::ForceDefaultLocale)
          Rails.logger.info "[Decidim::Pokecode] Force default locale enabled."
        else
          Rails.logger.info "[Decidim::Pokecode] Force default locale disabled."
        end
      end

      initializer "pokecode.open_data_hardening", before: :load_config_initializers do
        next unless Decidim::Pokecode.open_data_hardening_enabled

        def Decidim.open_data_manifests
          [
            CoreDataManifest.new(
              name: :taxonomies,
              collection: ->(organization) { Decidim::Taxonomy.where(organization:) },
              serializer: Decidim::Exporters::OpenDataTaxonomySerializer,
              include_in_open_data: true
            )
          ]
        end

        # The manifest keeps the first open data serializer it gets and the initiatives already set one,
        # so the authors are removed in its event
        ActiveSupport::Notifications.subscribe("decidim.serialize.initiatives.open_data_initiative_serializer") do |_event_name, data|
          data[:serialized_data].delete(:authors)
        end
      end

      initializer "pokecode.data_migrate", after: "decidim_core.data_migrate" do
        DataMigrate.configure do |config|
          config.data_migrations_path << root.join("db/data").to_s
        end
      end

      initializer "pokecode.solid_queue" do
        if Decidim::Pokecode.solid_queue_enabled
          # The dashboard is protected by the Decidim session, so the authenticity token can be verified
          SolidQueueMonitor.csrf_protection_enabled = true
          Decidim::Core::Engine.routes do
            authenticate :user, ->(u) { u.admin? } do
              mount SolidQueueMonitor::Engine => "/solid_queue"
            end
          end
          Rails.logger.info "[Decidim::Pokecode] Solid Queue Web UI enabled."
        else
          Rails.logger.info "[Decidim::Pokecode] Solid Queue Web UI disabled."
        end
      end

      initializer "pokecode.health_check_ssl_exclusion", before: :build_middleware_stack do |app|
        if defined?(HealthCheck)
          # Ensure health_check endpoints bypass SSL redirection for Docker/load balancer health checks
          app.config.ssl_options ||= {}
          app.config.ssl_options[:redirect] ||= {}
          app.config.ssl_options[:redirect][:exclude] = ->(request) { request.path =~ /health_check/ }
          Rails.logger.info "[Decidim::Pokecode] SSL exclusion for health_check enabled."
        end

        if Decidim::Pokecode.queue_adapter.present?
          ActiveJob::Base.queue_adapter = Decidim::Pokecode.queue_adapter.to_sym
          Rails.logger.info "[Decidim::Pokecode] ActiveJob queue adapter set to #{Decidim::Pokecode.queue_adapter}."
        else
          Rails.logger.info "[Decidim::Pokecode] ActiveJob queue adapter not set."
        end
      end

      initializer "pokecode.zeitwerk_ignore_deface" do
        Rails.autoloaders.main.ignore(Pokecode::Engine.root.join("app/overrides"))
      end

      initializer "pokecode.ignore_comments_seed" do
        # TODO: Remove this workaround when https://github.com/decidim/decidim/issues/17795 is fixed.
        comments_seed_file = File.join(
          Gem.loaded_specs.fetch("decidim-comments").full_gem_path,
          "app/models/decidim/comments/seed.rb"
        )
        Rails.autoloaders.main.ignore(comments_seed_file)
      end

      initializer "pokecode.sentry" do
        if Decidim::Pokecode.sentry_enabled
          Sentry.init do |config|
            config.dsn = Decidim::Pokecode.sentry_dsn
            # get breadcrumbs from logs
            config.breadcrumbs_logger = [:active_support_logger, :http_logger]
            # Add data like request headers and IP for users, if applicable;
            # see https://docs.sentry.io/platforms/ruby/data-management/data-collected/ for more info
            config.send_default_pii = true
            config.include_local_variables = true
          end
          Rails.logger.info "[Decidim::Pokecode] Sentry enabled to DSN #{Decidim::Pokecode.sentry_dsn}."
        else
          Rails.logger.info "[Decidim::Pokecode] Sentry disabled."
        end
      end

      initializer "pokecode.health_check" do
        if defined?(HealthCheck)
          if (additional = ENV.fetch("HEALTHCHECK_ADDITIONAL_CHECKS", nil))
            HealthCheck.setup do |config|
              config.standard_checks += additional.split
            end
          end

          if (exclude = ENV.fetch("HEALTHCHECK_EXCLUDE_CHECKS", "emailconf"))
            HealthCheck.setup do |config|
              config.standard_checks -= exclude.split
            end
          end

          Rails.logger.info "[Decidim::Pokecode] HealthCheck enabled."
        else
          Rails.logger.info "[Decidim::Pokecode] HealthCheck disabled."
        end
      end

      initializer "pokecode.deface_enabled" do
        config.deface.enabled = ENV["DB_ADAPTER"].blank? || ENV.fetch("DB_ADAPTER", nil) == "postgresql" if config.respond_to?(:deface)
      end

      initializer "pokecode.content_security_policies_extra" do
        Decidim.configure do |config|
          config.content_security_policies_extra ||= {}
          config.content_security_policies_extra.merge!(Decidim::Pokecode.content_security_policies_extra)
        end
      end

      initializer "pokecode.logger" do
        if ENV["RAILS_LOG_TO_STDOUT"].present?
          if defined?(SemanticLogger) && Rails.env.production?
            $stdout.sync = true

            # Remove any existing file appenders
            SemanticLogger.appenders.each do |appender|
              SemanticLogger.remove_appender(appender) if appender.is_a?(SemanticLogger::Appender::File)
            end

            config.semantic_logger.add_appender(io: $stdout, formatter: config.rails_semantic_logger.format)
            Rails.logger.info "[Decidim::Pokecode] SemanticLogger logging to STDOUT enabled."
          else
            logger = ActiveSupport::Logger.new($stdout)
            logger.formatter = config.log_formatter
            config.logger = ActiveSupport::TaggedLogging.new(logger)
            Rails.logger.info "[Decidim::Pokecode] ActiveSupport::Logger logging to STDOUT enabled."
          end
        else
          Rails.logger.info "[Decidim::Pokecode] Logging to STDOUT disabled."
        end
      end

      initializer "pokecode.rack_attack" do
        if Rails.env.production? || Rails.env.test?
          # Provided that trusted users use an HTTP request param named skip_rack_attack
          # with this you can perform apache benchmark test like this:
          # ab -n 2000 -c 20 'https://decidim.url/?skip_rack_attack=some-secret'
          Rack::Attack.safelist("bypass active storage") do |request|
            # skip rails active storage routes
            request.path.start_with?("/rails/active_storage")
          end

          if Decidim::Pokecode.rack_attack_skip
            Rack::Attack.safelist("bypass with secret param") do |request|
              # Requests are allowed if the return value is truthy
              request.params["skip_rack_attack"] == Decidim::Pokecode.rack_attack_skip
            end
          end

          if Decidim::Pokecode.rack_attack_ips.present?
            Decidim::Pokecode.rack_attack_ips.each do |ip|
              Rack::Attack.safelist_ip(ip)
            end
          end
        end
      end

      initializer "pokecode.shakapacker.assets_path" do
        Decidim.register_assets_path File.expand_path("app/packs", root)
      end
    end
  end
end
