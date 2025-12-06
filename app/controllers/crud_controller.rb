class CrudController < ApplicationController
  include Pagy::Method
  include Resourceable

  def index
    # Start with base collection, scoped to parent if nested route
    collection = base_collection

    # Apply search if query present
    if params[:q].present? && resource_class.respond_to?(:search)
      collection = resource_class.search(collection, params[:q])
    end

    # Apply filters if present
    if params[:filters].present? && resource_class.respond_to?(:apply_filters)
      collection = resource_class.apply_filters(collection, params[:filters])
    end

    # Apply pagination
    if resource_class.paginate?
      @pagy, @collection = pagy(collection, items: resource_class.per_page)
    else
      @collection = collection
      @pagy = nil
    end

    respond_to do |format|
      format.html {  }
      format.json { render json: @collection }
    end
  end

  def show
    @record = find_record
    respond_to do |format|
      format.html {  }
      format.json { render json: @record }
    end
  end

  def edit
    @record = find_record
  end

  def update
    @record = find_record
    if @record.update(permitted_params)
      respond_to do |format|
        format.html { redirect_to polymorphic_path(route_scope + [ @record ]), notice: "#{model_class.model_name.human} was successfully updated." }
        format.json { render json: @record }
      end
    else
      render :edit
    end
  end

  def new
    @record = build_record
  end

  def create
    @record = build_record(permitted_params)
    if @record.save
      respond_to do |format|
        format.html { redirect_to polymorphic_path(route_scope + [ @record ]), notice: "#{model_class.model_name.human} was successfully created." }
        format.json { render json: @record, status: :created }
      end
    else
      render :new
    end
  end

  def destroy
    @record = find_record
    @record.destroy
    respond_to do |format|
      format.html { redirect_to polymorphic_path(route_scope + [ model_class ]), notice: "#{model_class.model_name.human} was successfully deleted." }
      format.json { head :no_content }
    end
  end

  private

  def permitted_params
    # Use resource class permitted_attributes if available, otherwise raise error
    if resource_class.respond_to?(:permitted_attributes)
      # Build the permitted params array, handling has_many associations
      permitted = resource_class.permitted_attributes.map do |attr|
        # If attribute ends with _ids, it's a has_many association that accepts an array
        if attr.to_s.end_with?("_ids")
          { attr => [] }
        else
          attr
        end
      end

      params.require(model_class.model_name.param_key).permit(permitted)
    else
      raise NotImplementedError, "You must implement permitted_attributes in #{resource_class} or override permitted_params in your controller"
    end
  end

  # Get the base collection, scoped to parent if nested route
  def base_collection
    if parent_record
      # For nested routes, scope to parent association
      # e.g., author.books
      association_name = model_class.model_name.plural
      parent_record.public_send(association_name)
    else
      model_class.all
    end
  end

  # Find a record, scoped to parent if nested route
  def find_record
    base_collection.find(params[:id])
  end

  # Build a new record, with parent association if nested route
  def build_record(attributes = {})
    if parent_record
      association_name = model_class.model_name.plural
      parent_record.public_send(association_name).build(attributes)
    else
      model_class.new(attributes)
    end
  end
end
