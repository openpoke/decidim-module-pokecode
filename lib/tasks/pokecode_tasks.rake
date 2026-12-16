# frozen_string_literal: true

require "decidim/pokecode/config_files"

namespace :pokecode do
  desc "Copies configuration files to the host application."
  task :copy_config_files do
    Decidim::Pokecode.config_files.each do |path, checks|
      source_path = Decidim::Pokecode::Engine.root.join("files/#{path}")
      full_path = Rails.root.join(path)
      next unless File.exist?(source_path)

      puts "Checking #{full_path}"

      content = File.exist?(full_path) ? File.read(full_path) : ""
      if checks.all? { |line| content.include?(line) }
        puts "  - Skipped (meets all conditions)"
        next
      else
        puts "  - Copying configuration file"
        FileUtils.mkdir_p(full_path.dirname)
        FileUtils.cp(source_path, full_path)
      end
    end
  end

  desc "Copies the module migrations to the host application."
  task :install_migrations do
    ENV["FROM"] = "decidim_pokecode"
    # decidim:upgrade has already invoked this task for the core modules
    Rake::Task["railties:install:migrations"].reenable
    Rake::Task["railties:install:migrations"].invoke
  end

  desc "Warns when the application has its own service worker, which replaces the one of the module."
  task :check_service_worker do
    path = "app/packs/src/decidim/sw/sw.js"
    next unless Rails.root.join(path).exist?

    puts "⚠️ #{path} replaces the service worker of decidim-pokecode, so private pages can be cached. Remove the file to use the one of the module."
  end

  namespace :open_data do
    desc "Removes the generated open data files of all organizations. Decidim generates them again when needed."
    task purge: :environment do
      removed, failed = Decidim::Pokecode::OpenData.purge_files

      removed.each { |filename| puts "Removed #{filename}" }
      puts "#{removed.size} open data files removed"
      next if failed.empty?

      errors = failed.map { |filename, error| "#{filename}: #{error}" }
      abort "Could not remove these files, run the task again:\n#{errors.join("\n")}"
    end
  end
end
