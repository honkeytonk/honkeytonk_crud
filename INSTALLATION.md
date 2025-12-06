# Installation Guide

## Using the Gem in a New Rails Application

### 1. Add to Gemfile

```ruby
# For local development (path to gem)
gem 'rails_crud', path: '../path/to/rails_crud'

# Or from git (once published)
# gem 'rails_crud', git: 'https://github.com/yourusername/rails_crud'

# Or from RubyGems (once published)
# gem 'rails_crud'
```

### 2. Install Dependencies

```bash
bundle install
```

### 3. That's it!

The gem automatically configures itself with zero configuration required!

## What Gets Configured Automatically

- ✅ **CrudController** - Available as base controller
- ✅ **ApplicationResource** - Available for resource configuration
- ✅ **CRUD Views** - Shared views automatically available
- ✅ **CRUD Generator** - `rails generate crud` command ready to use
- ✅ **Pagy Integration** - Pagination automatically included
- ✅ **Helpers** - RailsCrudHelper methods available in views

## Quick Start

### Generate Your First CRUD Resource

```bash
bin/rails generate crud Product name:string price:decimal description:text
bin/rails db:migrate
```

### Visit `/products`

You now have a fully functional CRUD interface!

## Application Requirements

The gem works best with:

- **Tailwind CSS** - For styling (the gem views use Tailwind classes)
- **SimpleForm** - For form generation (recommended but not strictly required)
- **Rails Icons** - For icons in buttons (optional but recommended)

### Quick Setup for New Apps

```ruby
# Gemfile
gem 'tailwindcss-rails'
gem 'simple_form'
gem 'rails_icons'
```

```bash
bundle install
bin/rails tailwindcss:install
bin/rails generate simple_form:install
```

## Customization

### Create Your Own ApplicationResource

If you want to customize the base resource behavior, create `app/resources/application_resource.rb` in your app:

```ruby
# app/resources/application_resource.rb
class ApplicationResource
  # Your custom resource configuration here
  # This will be used by all generated resources

  class << self
    # Override any methods from the gem's ApplicationResource
    def format_field(record, field, view_context = nil)
      # Your custom formatting
      super
    end
  end
end
```

The gem's ApplicationResource will only be used if you don't define your own.

### Override Helper Methods

```ruby
# app/helpers/application_helper.rb
module ApplicationHelper
  include RailsCrudHelper

  # Override gem methods
  def options_for_filter(filter_field, model_class)
    # Custom logic
    super  # Fall back to gem's implementation
  end
end
```

## Troubleshooting

### Views Not Found

Make sure the gem is in your Gemfile and `bundle install` has been run. The gem automatically prepends its view paths.

### Generator Not Available

Try running:
```bash
bin/rails generate --help
```

You should see `crud` in the list of available generators.

### Pagy Errors

Make sure you have pagy >= 9.0 in your Gemfile:
```ruby
gem 'pagy', '~> 43.0'
```

## Upgrading

When upgrading the gem, always run:
```bash
bundle update rails_crud
bin/rails rails_crud:install:migrations  # If any
```

## Support

For issues or questions, please open an issue on GitHub.
