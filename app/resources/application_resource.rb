class ApplicationResource
  class << self
    include ActionView::Helpers::AssetTagHelper
    include ActionView::Helpers::UrlHelper
    include Rails.application.routes.url_helpers
    # DSL method: Define which fields should be shown in tables
    # Usage: table_fields :id, :name, :email
    def table_fields(*fields)
      if fields.any?
        @table_fields = fields
      else
        @table_fields || (raise NotImplementedError, "You must define table_fields in #{name}")
      end
    end

    # DSL method: Define which attributes are permitted for strong parameters
    # Usage: permitted_attributes :name, :email, :password
    def permitted_attributes(*attributes)
      if attributes.any?
        @permitted_attributes = attributes
      else
        @permitted_attributes || (raise NotImplementedError, "You must define permitted_attributes in #{name}")
      end
    end

    # DSL method: Define pagination items per page (defaults to 10)
    # Usage: per_page 25
    # Usage: per_page false (to disable pagination)
    def per_page(count = nil)
      if count.nil?
        @per_page.nil? ? 10 : @per_page
      else
        @per_page = count
      end
    end

    # Optional: Check if pagination is enabled
    def paginate?
      per_page != false
    end

    # DSL method: Define which fields are searchable
    # Usage: searchable_fields :title, :description, :author
    def searchable_fields(*fields)
      if fields.any?
        @searchable_fields = fields
      else
        @searchable_fields || []
      end
    end

    # DSL method: Define available filters
    # Usage: filters :status, :category
    def filters(*filter_names)
      if filter_names.any?
        @filters = filter_names
      else
        @filters || []
      end
    end

    # Default search implementation
    # Searches across all searchable fields using LIKE
    # Can be overridden in subclasses for custom search logic
    def search(collection, query)
      return collection if searchable_fields.empty?

      conditions = searchable_fields.map do |field|
        "LOWER(CAST(#{field} AS TEXT)) LIKE LOWER(?)"
      end.join(" OR ")

      collection.where(conditions, *([ "%#{query}%" ] * searchable_fields.length))
    end

    # Default filter implementation
    # Applies filters as exact matches
    # Can be overridden in subclasses for custom filter logic
    def apply_filters(collection, filter_params)
      filter_params.each do |key, value|
        next if value.blank?
        next unless filters.include?(key.to_sym)

        collection = collection.where(key => value)
      end
      collection
    end

    # Optional: Define field labels (defaults to humanized field name)
    # Can be overridden in subclasses to provide custom labels
    def field_label(field)
      field.to_s.humanize
    end

    # Optional: Define field formatters
    # Can be overridden in subclasses to provide custom formatting
    # @param record [ActiveRecord::Base] The record to format
    # @param field [Symbol] The field name
    # @param view_context [ActionView::Base] The view context (optional, for rendering helpers)
    # @param context [Symbol] The context where the field is being displayed (:index, :show)
    def format_field(record, field, view_context = nil, context: :index)
      value = record.public_send(field)

      # Handle Action Text rich text
      if defined?(ActionText) && value.is_a?(ActionText::RichText)
        if context == :show && view_context
          # For show views, render the full HTML content
          return view_context.content_tag(:div, value.to_s.html_safe, class: "trix-content")
        else
          # For index/table views, show truncated plain text
          text = value.to_plain_text.strip
          return text.blank? ? "(empty)" : text.truncate(100)
        end
      end

      # Handle Active Storage attachments
      if value.is_a?(ActiveStorage::Attached::One)
        return value.attached? ? "✓ Attached" : "No file"
      elsif value.is_a?(ActiveStorage::Attached::Many)
        return "#{value.count} file(s)"
      end

      # Handle has_many associations (returns ActiveRecord::Associations::CollectionProxy)
      if value.respond_to?(:to_ary) && value.respond_to?(:klass) && value.klass < ApplicationRecord
        # It's a has_many association - display count and names
        items = value.limit(3).map(&:to_s)
        count = value.count

        if count == 0
          return "None"
        elsif count <= 3
          return items.join(", ")
        else
          return "#{items.join(", ")} (+#{count - 3} more)"
        end
      end

      value
    end

    # Optional: Define input type for form fields
    # Returns the SimpleForm input type (e.g., :date, :datetime, :time, :string, :text, :boolean, :file, :select, :multi_select, :rich_text_area)
    def input_type(attribute, model_class)
      attribute_name = attribute.to_s

      # Check if it's a has_rich_text attribute (Action Text)
      if rich_text_attribute?(attribute_name, model_class)
        return :rich_text_area
      end

      # Check if it's an Active Storage attachment
      if active_storage_attachment?(attribute_name, model_class)
        return :file
      end

      # Check if it's a has_many association (ends with _ids)
      if has_many_association?(attribute_name, model_class)
        return :multi_select
      end

      # Check if it's a belongs_to association (ends with _id)
      if belongs_to_association?(attribute_name, model_class)
        return :select
      end

      # Check naming conventions first
      return :datetime if attribute_name.end_with?("_at")
      return :date if attribute_name.end_with?("_on") || attribute_name.end_with?("_date")
      return :time if attribute_name.end_with?("_time")

      # Check database column type if available
      if model_class.respond_to?(:columns_hash)
        column = model_class.columns_hash[attribute_name]
        return column_type_to_input_type(column.type) if column
      end

      # Default to :string
      :string
    end

    # Check if an attribute is a rich text attribute (Action Text)
    def rich_text_attribute?(attribute_name, model_class)
      return false unless defined?(ActionText)
      return false unless model_class.respond_to?(:reflections)

      # Action Text creates a has_one association named "rich_text_#{attribute_name}"
      reflection_name = "rich_text_#{attribute_name}"
      reflection = model_class.reflections[reflection_name]

      reflection && reflection.options[:class_name] == "ActionText::RichText"
    end

    # Check if an attribute is an Active Storage attachment
    def active_storage_attachment?(attribute_name, model_class)
      return false unless model_class.respond_to?(:reflect_on_all_attachments)

      model_class.reflect_on_all_attachments.any? { |reflection| reflection.name.to_s == attribute_name }
    end

    # Check if an attribute is a belongs_to association
    def belongs_to_association?(attribute_name, model_class)
      return false unless attribute_name.end_with?("_id")
      return false unless model_class.respond_to?(:reflect_on_association)

      association_name = attribute_name.gsub(/_id$/, "")
      reflection = model_class.reflect_on_association(association_name.to_sym)

      reflection && reflection.macro == :belongs_to
    end

    # Check if an attribute is a has_many, has_many through, or has_and_belongs_to_many association
    def has_many_association?(attribute_name, model_class)
      return false unless model_class.respond_to?(:reflect_on_association)
      return false unless attribute_name.to_s.end_with?("_ids")

      # For has_many associations, the attribute name should end with _ids
      # e.g., genre_ids for has_and_belongs_to_many :genres
      # Rails uses singular_ids to reference plural association name
      association_name = attribute_name.to_s.gsub(/_ids$/, "").pluralize
      reflection = model_class.reflect_on_association(association_name.to_sym)

      reflection && [ :has_many, :has_and_belongs_to_many ].include?(reflection.macro)
    end

    # Optional: Provide collection for association select fields
    # Can be overridden in subclasses to provide custom collections
    def collection_for(attribute, model_class)
      # Check if it's a has_many association
      if attribute.to_s.end_with?("_ids")
        # Rails uses singular_ids to reference plural association name
        association_name = attribute.to_s.gsub(/_ids$/, "").pluralize

        if model_class.respond_to?(:reflect_on_association)
          reflection = model_class.reflect_on_association(association_name.to_sym)
          if reflection && [ :has_many, :has_and_belongs_to_many ].include?(reflection.macro)
            associated_class = reflection.klass
            return associated_class.all
          end
        end
      end

      # Check if it's a belongs_to association
      if attribute.to_s.end_with?("_id")
        association_name = attribute.to_s.gsub(/_id$/, "")

        if model_class.respond_to?(:reflect_on_association)
          reflection = model_class.reflect_on_association(association_name.to_sym)
          if reflection && reflection.macro == :belongs_to
            associated_class = reflection.klass
            return associated_class.all
          end
        end
      end

      nil
    end

    private

    def column_type_to_input_type(column_type)
      case column_type
      when :date then :date
      when :datetime, :timestamp then :datetime
      when :time then :time
      when :boolean then :boolean
      when :text then :text
      when :integer then :integer
      when :decimal then :decimal
      when :float then :float
      else :string
      end
    end
  end
end
