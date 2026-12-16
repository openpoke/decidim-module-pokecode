# frozen_string_literal: true

base_path = File.expand_path("..", __dir__)

# Prepended so the files of this module (like src/decidim/sw/sw.js) take precedence over the ones in Decidim
Decidim::Shakapacker.register_path("#{base_path}/app/packs", prepend: true)
Decidim::Shakapacker.register_entrypoints(
  decidim_pokecode: "#{base_path}/app/packs/entrypoints/decidim_pokecode.js"
)
Decidim::Shakapacker.register_stylesheet_import("stylesheets/decidim/pokecode/pokecode")
