# HonkeytonkCRUD

A complete CRUD framework for Rails applications with minimal configuration. Generate full-featured CRUD interfaces with search, filtering, pagination, and automatic form generation in seconds.

## Features

- 🚀 **Zero Configuration** - Works out of the box with sensible defaults
- 🎨 **Tailwind CSS** - Beautiful, modern UI with Tailwind CSS v4
- 🔍 **Search & Filtering** - Built-in search and dropdown filters
- 📄 **Pagination** - Integrated Pagy pagination
- 🔗 **Associations** - Automatic handling of belongs_to, has_many, has_and_belongs_to_many
- 📁 **File Uploads** - Automatic Active Storage support
- 🌲 **Namespaces** - Full support for namespaced models (e.g., Admin::Product)
- 🪹 **Nested Routes** - Automatic nested resource handling
- 📱 **Responsive** - Mobile-friendly responsive design

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'honkeytonk_crud', path: 'gems/honkeytonk_crud'
```

And then execute:

```bash
bundle install
```

The gem automatically configures itself - no additional setup required!

## Quick Start

### 1. Generate a CRUD resource

```bash
bin/rails generate crud Book title:string author:string isbn:string published_date:date
```

This creates:
- Model with migration
- Resource class for configuration
- Controller inheriting from CrudController
- Routes

### 2. Run migrations

```bash
bin/rails db:migrate
```

### 3. You're done!

Visit `/books` and you have a fully functional CRUD interface with:
- Index page with table, search, and pagination
- Create form with validation
- Show page
- Edit form
- Delete with confirmation

## Usage

### Basic Resource

```ruby
class BookResource < ApplicationResource
  table_fields :id, :title, :author, :isbn, :published_date
  permitted_attributes :title, :author, :isbn, :published_date
  per_page 15
end
```

### Search

```ruby
class BookResource < ApplicationResource
  searchable_fields :title, :isbn  # Enables search box
  # ... other configuration
end
```

### Filtering

```ruby
class AuthorResource < ApplicationResource
  filters :nationality  # Adds dropdown filter
  # ... other configuration
end
```

### belongs_to Associations

```bash
bin/rails generate crud Book title:string author:references
```

The form automatically shows an "Author" dropdown!

### has_many Associations

```ruby
class Book < ApplicationRecord
  has_and_belongs_to_many :genres
end

class BookResource < ApplicationResource
  table_fields :id, :title, :genres
  permitted_attributes :title, :genre_ids  # Automatic multi-select!
end
```

### Namespaced Models

```bash
bin/rails generate crud Admin::Product name:string price:decimal
```

Creates namespaced controllers, resources, and routes automatically!

### Nested Routes

```ruby
# config/routes.rb
resources :authors do
  resources :books
end
```

The framework automatically scopes books to authors - no controller changes needed!

## Customization

### Custom Field Formatting

```ruby
class BookResource < ApplicationResource
  class << self
    def format_field(record, field, view_context = nil)
      case field
      when :published_date
        record.published_date&.strftime("%B %d, %Y")
      else
        super
      end
    end
  end
end
```

### Custom Search Logic

```ruby
class BookResource < ApplicationResource
  class << self
    def search(collection, query)
      collection.left_joins(:author).where(
        "LOWER(books.title) LIKE LOWER(?) OR LOWER(authors.name) LIKE LOWER(?)",
        "%#{query}%", "%#{query}%"
      )
    end
  end
end
```

### Custom Filter Options

```ruby
# app/helpers/application_helper.rb
module ApplicationHelper
  include HonkeytonkCrudHelper

  def options_for_filter(filter_field, model_class)
    case filter_field
    when :price_range
      [["Under $10", "under_10"], ["$10-$50", "10_to_50"], ["Over $50", "over_50"]]
    else
      super  # Use default
    end
  end
end
```

## Requirements

- Rails >= 7.0
- Ruby >= 3.0
- Pagy ~> 9.0

## What Gets Generated

When you run `bin/rails generate crud Book title:string`:

```
create  db/migrate/xxx_create_books.rb
create  app/models/book.rb
create  app/resources/book_resource.rb
create  app/controllers/books_controller.rb
route   resources :books
```

**No views are generated** - the gem provides shared views that work for all resources!

## Architecture

- **CrudController** - Base controller with all CRUD actions
- **ApplicationResource** - Configuration DSL for resources
- **Resourceable** - Concern for controller integration
- **Shared Views** - ERB templates that adapt to your resources
- **Generator** - Rails generator for quick scaffolding

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Contributing

Bug reports and pull requests are welcome!
