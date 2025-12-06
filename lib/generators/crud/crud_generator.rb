require "rails/generators"
require "rails/generators/rails/model/model_generator"

class CrudGenerator < Rails::Generators::NamedBase
  source_root File.expand_path("templates", __dir__)

  argument :attributes, type: :array, default: [], banner: "field:type field:type"

  class_option :skip_migration, type: :boolean, default: false, desc: "Skip migration file generation"
  class_option :skip_model, type: :boolean, default: false, desc: "Skip model file generation"
  class_option :skip_controller, type: :boolean, default: false, desc: "Skip controller file generation"
  class_option :skip_resource, type: :boolean, default: false, desc: "Skip resource file generation"
  class_option :skip_routes, type: :boolean, default: false, desc: "Skip routes injection"

  def create_model
    return if options[:skip_model]

    # Generate the model using Rails' built-in model generator
    generate "model", "#{name} #{attributes_string}", "--skip-test-framework" unless options[:skip_migration]
  end

  def create_resource
    return if options[:skip_resource]

    template "resource.rb.tt", File.join("app/resources", class_path, "#{file_name}_resource.rb")
  end

  def create_controller
    return if options[:skip_controller]

    template "controller.rb.tt", File.join("app/controllers", class_path, "#{file_name.pluralize}_controller.rb")
  end

  def add_routes
    return if options[:skip_routes]

    # Handle namespaced routes
    if namespace?
      # For namespaced resources, add the route within the namespace block
      route_code = namespaced_route_code
      route route_code
    else
      route "resources :#{file_name.pluralize}"
    end
  end

  private

  def attributes_string
    attributes.map { |attr| "#{attr.name}:#{attr.type}" }.join(" ")
  end

  def permitted_attributes
    # Get all attribute names except timestamps
    attrs = attributes.reject { |attr| %w[created_at updated_at].include?(attr.name) }
    attrs.map { |attr| ":#{attr.name}" }.join(", ")
  end

  def table_fields
    # Include id and all attributes
    ([ :id ] + attributes.map { |attr| attr.name.to_sym }).map { |f| ":#{f}" }.join(", ")
  end

  def model_class_name
    name.camelize
  end

  def resource_class_name
    "#{model_class_name}Resource"
  end

  def controller_class_name
    "#{name.pluralize.camelize}Controller"
  end

  def namespace?
    class_path.any?
  end

  def namespace_name
    class_path.join("::").camelize if namespace?
  end

  def namespaced_route_code
    # Build nested namespace blocks for the route
    # e.g., for Admin::Settings::Book, generate:
    # namespace :admin do
    #   namespace :settings do
    #     resources :books
    #   end
    # end
    indent = "  "
    closing = ""

    code = class_path.map.with_index do |path, index|
      spaces = indent * (index + 1)
      closing = "#{indent * (index + 1)}end\n" + closing
      "#{spaces}namespace :#{path} do\n"
    end.join

    code + "#{indent * (class_path.length + 1)}resources :#{file_name.pluralize}\n" + closing
  end
end
