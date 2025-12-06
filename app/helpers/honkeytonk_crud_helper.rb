module HonkeytonkCrudHelper
  # Generate options for filter dropdowns
  # Override this method in ApplicationHelper to provide custom filter options for specific fields
  def options_for_filter(filter_field, model_class)
    # Get distinct values from the database for this field
    values = model_class.distinct.pluck(filter_field).compact.sort

    # If values are boolean, provide Yes/No options
    if values.all? { |v| v.is_a?(TrueClass) || v.is_a?(FalseClass) }
      return [["Yes", true], ["No", false]]
    end

    # For other types, return the distinct values
    values.map { |v| [v.to_s, v] }
  end
end
