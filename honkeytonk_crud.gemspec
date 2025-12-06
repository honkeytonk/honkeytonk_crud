require_relative "lib/honkeytonk_crud/version"

Gem::Specification.new do |spec|
  spec.name        = "honkeytonk_crud"
  spec.version     = HonkeytonkCrud::VERSION
  spec.authors     = ["Johan André"]
  spec.email       = ["johan@significantbit.se"]
  spec.homepage    = "https://github.com/honkeytonk/honkeytonk_crud"
  spec.summary     = "A complete CRUD framework for Rails with minimal configuration"
  spec.description = "HonkeytonkCRUD provides a complete CRUD framework with automatic form generation, search, filtering, pagination, and support for all association types. Just define your resources and you're ready to go!"
  spec.license     = "MIT"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.require_paths = ["lib"]

  # Rails dependencies
  spec.add_dependency "rails", ">= 7.0"
  spec.add_dependency "pagy", ">= 9.0"
  spec.add_dependency "simple_form", ">= 5.0"
  spec.add_dependency "rails_icons", ">= 1.5"

  # Development dependencies
  spec.add_development_dependency "rspec-rails"
end
