require "pagy"

module RailsCrud
  class Railtie < ::Rails::Railtie
    GEM_ROOT = File.expand_path("../..", __dir__)

    # Configure paths before initialization
    config.before_initialize do |app|
      # Add gem's views to the view path
      app.config.paths["app/views"].unshift(File.join(GEM_ROOT, "app/views"))
    end

    # Load gem classes after ApplicationController is available
    config.after_initialize do
      # Manually require gem classes
      require File.join(GEM_ROOT, "app/controllers/concerns/resourceable.rb")
      require File.join(GEM_ROOT, "app/resources/application_resource.rb")
      require File.join(GEM_ROOT, "app/helpers/rails_crud_helper.rb")
      require File.join(GEM_ROOT, "app/controllers/crud_controller.rb")
    end

    initializer "rails_crud.helpers", after: :load_config_initializers do
      ActiveSupport.on_load(:action_controller_base) do
        helper RailsCrudHelper
      end
    end

    # Include Pagy method in controllers
    initializer "rails_crud.pagy" do
      ActiveSupport.on_load(:action_controller_base) do
        include Pagy::Method
      end
    end
  end
end
