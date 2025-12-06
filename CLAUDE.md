# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

RailsCRUD is a Rails engine gem that provides a complete CRUD framework with minimal configuration. It generates full-featured CRUD interfaces with search, filtering, pagination, and automatic form generation.

## Core Architecture

### Shared View System

The gem uses a **single set of shared views** (`app/views/crud/*.erb`) that dynamically adapt to any resource. No views are generated per resource. This is the core architectural concept:

- Views query the resource class configuration (via `resource_class` helper)
- Forms are automatically built based on `permitted_attributes` and model introspection
- Tables display fields based on `table_fields` configuration

### Three-Layer Pattern

1. **CrudController** (`app/controllers/crud_controller.rb`)
   - Base controller with all 7 RESTful actions (index, show, new, create, edit, update, destroy)
   - Generated controllers inherit from this with zero code
   - Handles nested routes automatically via `Resourceable` concern

2. **ApplicationResource** (`app/resources/application_resource.rb`)
   - DSL for configuring resource behavior (table_fields, permitted_attributes, per_page, searchable_fields, filters)
   - Field formatting logic via `format_field` (handles ActiveText, ActiveStorage, associations)
   - Input type detection via `input_type` (datetime, date, file, select, multi_select, rich_text_area)
   - Default search/filter implementations (overridable per resource)

3. **Resourceable Concern** (`app/controllers/concerns/resourceable.rb`)
   - Provides helper methods: `model_class`, `resource_class`, `parent_record`, `route_scope`
   - Auto-detects parent records from params for nested routes (e.g., `/authors/:author_id/books`)
   - Handles namespaced controllers (e.g., `Admin::BooksController` → `Admin::Book`)

### Railtie Integration

The `RailsCrud::Railtie` (`lib/rails_crud/railtie.rb`):
- Prepends gem views to Rails view path (`config.paths["app/views"].unshift`)
- Loads gem classes after Rails initialization
- Includes Pagy pagination in all controllers
- Makes `RailsCrudHelper` available globally

## Generator (`lib/generators/crud/crud_generator.rb`)

```bash
bin/rails generate crud Book title:string author:references
```

Creates 4 files:
1. Migration (via Rails model generator)
2. Model (`app/models/book.rb`)
3. Resource (`app/resources/book_resource.rb`) - configuration only
4. Controller (`app/controllers/books_controller.rb`) - inherits from CrudController
5. Adds route to `config/routes.rb`

Supports:
- Namespaced models: `bin/rails generate crud Admin::Product`
- Skip options: `--skip-migration`, `--skip-model`, etc.

## Key Conventions

### Resource Configuration Pattern

Every generated resource class follows this pattern:

```ruby
class BookResource < ApplicationResource
  table_fields :id, :title, :author_id, :published_date
  permitted_attributes :title, :author_id, :published_date
  searchable_fields :title  # Optional
  filters :status          # Optional
  per_page 15             # Optional (default: 10)
end
```

### Association Handling

- **belongs_to**: Attribute name ends with `_id` → auto-detected as `:select` input
- **has_many/habtm**: Attribute name ends with `_ids` → auto-detected as `:multi_select` input
- Form fields automatically fetch `collection_for(attribute, model_class)` for select options
- Table formatting via `format_field` shows counts or comma-separated names

### Nested Routes

When routes are nested (e.g., `resources :authors do resources :books end`):
- `parent_record` is auto-detected from params (`:author_id`)
- All queries are scoped: `parent_record.books`
- Forms automatically associate to parent
- `route_scope` builds polymorphic paths: `[author, book]`

## Development Commands

This is a gem, not a standalone Rails app. To develop:

```bash
# Install dependencies
bundle install

# Test in a host Rails app
# Add to host app's Gemfile:
gem 'rails_crud', path: '../path/to/rails_crud'

# In host app:
bundle install
bin/rails generate crud YourModel field:type
bin/rails db:migrate
```

## Customization Patterns

### Override format_field in Resource

```ruby
class BookResource < ApplicationResource
  class << self
    def format_field(record, field, view_context = nil, context: :index)
      case field
      when :price
        "$#{record.price}"
      else
        super
      end
    end
  end
end
```

### Override search logic

```ruby
class BookResource < ApplicationResource
  class << self
    def search(collection, query)
      collection.joins(:author).where(
        "books.title ILIKE ? OR authors.name ILIKE ?",
        "%#{query}%", "%#{query}%"
      )
    end
  end
end
```

### Override options_for_filter in ApplicationHelper

```ruby
module ApplicationHelper
  include RailsCrudHelper

  def options_for_filter(filter_field, model_class)
    case filter_field
    when :price_range
      [["Under $10", "low"], ["$10-$50", "medium"], ["Over $50", "high"]]
    else
      super
    end
  end
end
```

## Important Implementation Details

- **No DefaultResource class exists** - if `BookResource` is missing, error is raised
- **Strong parameters**: Built from `permitted_attributes` with automatic `_ids` array handling for has_many
- **Pagination**: Uses Pagy gem, included globally via Railtie
- **Active Storage**: Auto-detected via `active_storage_attachment?` and rendered as file inputs
- **Action Text**: Auto-detected via `rich_text_attribute?` and rendered as rich_text_area
- **Tailwind CSS**: Views use Tailwind v4 classes (gem assumes host app has Tailwind installed)
