module Resourceable
  extend ActiveSupport::Concern

  included do
    helper_method :model_class, :resource_class, :parent_record, :route_scope
  end

  private

  def model_class
    # Handle namespaced controllers
    # e.g., Admin::BooksController -> Admin::Book
    # e.g., BooksController -> Book
    controller_path.classify.constantize
  end

  def resource_class
    resource_class_name = "#{model_class}Resource"
    resource_class_name.constantize
  rescue NameError
    # If the specific resource class doesn't exist, use DefaultResource
    DefaultResource.configure_for(model_class)
  end

  # For nested routes, get the parent record
  # e.g., /authors/:author_id/books -> Author.find(params[:author_id])
  def parent_record
    return @parent_record if defined?(@parent_record)

    parent_param = parent_param_key
    @parent_record = parent_param ? parent_class.find(params[parent_param]) : nil
  end

  # Get the parent class for nested routes
  # e.g., /authors/:author_id/books -> Author
  def parent_class
    return nil unless parent_param_key

    parent_name = parent_param_key.to_s.gsub(/_id$/, '').classify
    parent_name.constantize
  rescue NameError
    nil
  end

  # Get the parent parameter key from params
  # e.g., params[:author_id] -> :author_id
  def parent_param_key
    @parent_param_key ||= params.keys.find { |key| key.to_s.end_with?('_id') && key.to_s != 'id' }&.to_sym
  end

  # Build the route scope for polymorphic paths
  # e.g., [parent_record, @record] or [@record]
  def route_scope
    parent_record ? [ parent_record ] : []
  end
end
