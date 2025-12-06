# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

HonkeytonkCRUD is a Rails engine gem that provides a complete CRUD framework with minimal configuration. It generates full-featured CRUD interfaces with search, filtering, pagination, and automatic form generation.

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

The `HonkeytonkCrud::Railtie` (`lib/honkeytonk_crud/railtie.rb`):
- Prepends gem views to Rails view path (`config.paths["app/views"].unshift`)
- Loads gem classes after Rails initialization
- Includes Pagy pagination in all controllers
- Makes `HonkeytonkCrudHelper` available globally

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
gem 'honkeytonk_crud', path: '../path/to/honkeytonk_crud'

# In host app:
bundle install
bin/rails generate honkeytonk_crud:install  # Configure Tailwind CSS
bin/rails generate crud YourModel field:type
bin/rails db:migrate
```

## Tailwind CSS v4 Integration

The gem's views use Tailwind CSS v4 classes. **Critical setup required:**

### Install Generator (`lib/generators/honkeytonk_crud/install/install_generator.rb`)

```bash
bin/rails generate honkeytonk_crud:install
```

This generator automatically updates the host app's Tailwind CSS file (typically `app/assets/stylesheets/application.tailwind.css`) using the `@source` directive.

**How it works:**
1. Finds the Tailwind CSS file (checks `app/assets/stylesheets/application.tailwind.css`, `app/assets/stylesheets/application.css`, `app/assets/stylesheets/tailwind.css`, `app/assets/tailwind/application.css`)
2. Locates the actual gem installation via `Gem::Specification.find_by_name('honkeytonk_crud')`
3. Calculates the relative path from the CSS file to the gem's views directory
4. Inserts `@source` directive with the calculated path after existing `@source` directives or after `@import "tailwindcss"`

Example output:
```css
@source '../../../../../.rbenv/versions/3.2.0/lib/ruby/gems/3.2.0/gems/honkeytonk_crud-0.1.0/app/views/**/*.{html,html.erb,erb}';
```

**Path calculation strategy:**
- Uses `Gem::Specification` to find exact gem location
- Fallback to `$LOAD_PATH` search if gem spec not found
- Last resort: pattern-based glob path

**Why this is needed:**
- Tailwind v4 uses `@source` directives in CSS files (not config.js like v3)
- Gem location varies: system gems, rbenv/rvm, local path gems, etc.
- Without the gem's view paths, Tailwind won't detect classes used in gem views
- Result: Unstyled views with missing CSS

**Manual configuration:**
Run `bundle show honkeytonk_crud` to find gem location, then add to CSS file with relative path from CSS file to gem views.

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
  include HonkeytonkCrudHelper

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
