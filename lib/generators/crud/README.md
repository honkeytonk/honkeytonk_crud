# CRUD Generator

A custom Rails generator that creates a complete CRUD resource with minimal boilerplate.

## Overview

The CRUD generator creates everything you need for a working CRUD resource:
- Model with database migration
- Resource class for configuration
- Controller that inherits from CrudController
- Route entry

**No views are generated** because the CrudController provides shared views that work for all resources automatically.

## Usage

```bash
bin/rails generate crud NAME [field:type field:type] [options]
```

### Example

```bash
bin/rails generate crud Book title:string author:string isbn:string published_date:date page_count:integer
```

This creates:

#### 1. Model & Migration
```ruby
# app/models/book.rb
class Book < ApplicationRecord
end

# db/migrate/XXXXXX_create_books.rb
class CreateBooks < ActiveRecord::Migration[8.1]
  def change
    create_table :books do |t|
      t.string :title
      t.string :author
      t.string :isbn
      t.date :published_date
      t.integer :page_count
      t.timestamps
    end
  end
end
```

#### 2. Resource Class
```ruby
# app/resources/book_resource.rb
class BookResource < ApplicationResource
  table_fields :id, :title, :author, :isbn, :published_date, :page_count
  permitted_attributes :title, :author, :isbn, :published_date, :page_count
  per_page 15
end
```

#### 3. Controller
```ruby
# app/controllers/books_controller.rb
class BooksController < CrudController
  # All CRUD actions are handled by CrudController
  # Configuration is managed by BookResource
end
```

#### 4. Routes
```ruby
# config/routes.rb
resources :books  # Added automatically
```

## What You Get

After running the generator and migrating, you immediately have:

- ✅ `/books` - Index page with table, pagination, and search
- ✅ `/books/new` - Create form with validation
- ✅ `/books/:id` - Show page
- ✅ `/books/:id/edit` - Edit form
- ✅ DELETE action with confirmation

All with:
- Tailwind CSS styling
- SimpleForm integration
- HTML5 date/time pickers
- Active Storage support (for file uploads)
- Automatic field type detection
- Responsive design

## Options

| Option | Description |
|--------|-------------|
| `--skip-migration` | Skip migration file generation |
| `--skip-model` | Skip model file generation |
| `--skip-controller` | Skip controller file generation |
| `--skip-resource` | Skip resource file generation |
| `--skip-routes` | Skip routes injection |

## Field Types

All standard Rails field types are supported:

- `string`, `text`
- `integer`, `decimal`, `float`
- `boolean`
- `date`, `time`, `datetime`
- `references` (for associations)

### Example with Different Field Types

```bash
bin/rails generate crud Article \
  title:string \
  body:text \
  published:boolean \
  published_at:datetime \
  view_count:integer \
  rating:decimal \
  author:references
```

### Associations

The CRUD framework automatically handles all types of Active Record associations:

#### belongs_to Associations

When using `references`, the framework automatically:
- Detects the belongs_to association
- Shows a select dropdown in forms with all available records
- Displays the associated record's name (or `to_s`) in tables

**No extra configuration needed!** Just use `field:references` and everything works automatically.

```bash
# Generate a Book model with an Author association
bin/rails generate crud Book title:string isbn:string author:references

# The form will automatically show an "Author" dropdown
# The table will automatically display the author's name
```

#### has_many, has_many through, and has_and_belongs_to_many Associations

The framework also automatically handles multi-select associations:

```ruby
# In your model
class Book < ApplicationRecord
  has_and_belongs_to_many :genres
end

class Genre < ApplicationRecord
  has_and_belongs_to_many :books

  def to_s
    name  # Define to_s for nice display
  end
end

# In your resource - just add the _ids attribute
class BookResource < ApplicationResource
  table_fields :id, :title, :author, :genres  # Include the association in table
  permitted_attributes :title, :author_id, :genre_ids  # Add _ids for multi-select
  per_page 15
end
```

The framework will automatically:
- Show a **multi-select dropdown** in forms with all available records
- Display association items in tables (e.g., "Fiction, Science Fiction, Dystopian (+1 more)")
- Handle array parameters for updating associations
- Work with `has_many`, `has_many through`, and `has_and_belongs_to_many`

**Pro tip:** If you want custom display logic for associations, override `format_field` in your resource class:

```ruby
class BookResource < ApplicationResource
  # ...

  class << self
    def format_field(record, field, view_context = nil)
      case field
      when :author
        "#{record.author.name} (#{record.author.nationality})"
      when :genres
        record.genres.pluck(:name).join(" • ")  # Custom separator
      else
        super
      end
    end
  end
end
```

## Search and Filtering

The CRUD framework includes built-in search and filtering capabilities.

### Search

Enable search by defining `searchable_fields` in your resource:

```ruby
class BookResource < ApplicationResource
  table_fields :id, :title, :author, :isbn, :published_date
  permitted_attributes :title, :author_id, :isbn, :published_date
  searchable_fields :title, :isbn  # Enable search on these fields
  per_page 15
end
```

The search box will automatically appear in the index view and search across all specified fields using case-insensitive LIKE queries.

**Custom search logic:**

```ruby
class BookResource < ApplicationResource
  searchable_fields :title, :isbn

  class << self
    # Override for custom search behavior
    def search(collection, query)
      # Search in books and associated author names
      collection.left_joins(:author).where(
        "LOWER(books.title) LIKE LOWER(?) OR LOWER(authors.name) LIKE LOWER(?)",
        "%#{query}%", "%#{query}%"
      )
    end
  end
end
```

### Filtering

Define filters for dropdown/select-based filtering:

```ruby
class ProductResource < ApplicationResource
  table_fields :id, :name, :category, :status, :price
  permitted_attributes :name, :category, :status, :price
  searchable_fields :name
  filters :category, :status  # Enable filtering on these fields
  per_page 20
end
```

The filter dropdowns will automatically appear in the index view next to the search box. By default, filter options are populated from distinct values in the database.

**Custom filter options:**

You can customize the filter dropdown options by overriding the `options_for_filter` helper in your `ApplicationHelper`:

```ruby
# app/helpers/application_helper.rb
module ApplicationHelper
  def options_for_filter(filter_field, model_class)
    case filter_field
    when :price_range
      # Custom options for price range filter
      [
        ["Under $10", "under_10"],
        ["$10 - $50", "10_to_50"],
        ["Over $50", "over_50"]
      ]
    when :status
      # Custom status options with friendly labels
      [
        ["Available", "available"],
        ["Out of Stock", "out_of_stock"],
        ["Discontinued", "discontinued"]
      ]
    else
      # Default: get distinct values from database
      super
    end
  end
end
```

**Custom filter logic:**

Override `apply_filters` in your resource class for complex filtering:

```ruby
class ProductResource < ApplicationResource
  filters :category, :status, :price_range

  class << self
    def apply_filters(collection, filter_params)
      collection = super  # Apply default filters first

      # Custom price range filter
      if filter_params[:price_range].present?
        case filter_params[:price_range]
        when 'under_10'
          collection = collection.where('price < ?', 10)
        when '10_to_50'
          collection = collection.where('price BETWEEN ? AND ?', 10, 50)
        when 'over_50'
          collection = collection.where('price > ?', 50)
        end
      end

      collection
    end
  end
end
```

## Customizing Resources

After generation, you can customize the resource class:

```ruby
class BookResource < ApplicationResource
  table_fields :id, :title, :author, :isbn, :published_date, :page_count
  permitted_attributes :title, :author, :isbn, :published_date, :page_count
  per_page 20  # Change pagination

  class << self
    # Custom field formatting
    def format_field(record, field, view_context = nil)
      case field
      when :published_date
        record.published_date&.strftime("%B %d, %Y")
      when :page_count
        "#{record.page_count} pages"
      else
        super
      end
    end
  end
end
```

## Active Storage Support

The generator works seamlessly with Active Storage:

```bash
# Generate resource with attachment
bin/rails generate crud Product name:string price:decimal description:text

# Then add Active Storage attachment in model
# app/models/product.rb
class Product < ApplicationRecord
  has_one_attached :image
end

# Update resource to include attachment
# app/resources/product_resource.rb
class ProductResource < ApplicationResource
  table_fields :id, :image, :name, :price
  permitted_attributes :name, :price, :description, :image
  per_page 15
end
```

The form will automatically show a file upload field, and the table will display image thumbnails!

## Namespaced Resources

The CRUD generator supports namespaced models out of the box. Use `/` or `::` to specify the namespace:

```bash
# Generate an admin-namespaced Product
bin/rails generate crud Admin::Product name:string price:decimal stock:integer

# Or use slash notation
bin/rails generate crud admin/product name:string price:decimal stock:integer
```

This creates:

```ruby
# app/models/admin/product.rb
class Admin::Product < ApplicationRecord
end

# app/resources/admin/product_resource.rb
class Admin::ProductResource < ApplicationResource
  table_fields :id, :name, :price, :stock
  permitted_attributes :name, :price, :stock
  per_page 15
end

# app/controllers/admin/products_controller.rb
class Admin::ProductsController < CrudController
end
```

And adds the route:

```ruby
# config/routes.rb
namespace :admin do
  resources :products
end
```

**Accessing namespaced resources:**
- `/admin/products` - Index page
- `/admin/products/new` - New form
- `/admin/products/:id` - Show page
- `/admin/products/:id/edit` - Edit form

The CRUD framework automatically handles namespaced paths, so all views and links work correctly without any additional configuration!

## Nested Resources

The CRUD framework automatically supports nested routes. Simply define nested routes in your `routes.rb`:

```ruby
# config/routes.rb
resources :authors do
  resources :books
end
```

Now you can access books scoped to an author:

**Nested routes automatically:**
- Scope the collection to the parent (e.g., `author.books` instead of `Book.all`)
- Build new records with the parent association (e.g., `author.books.build`)
- Generate correct nested paths (e.g., `/authors/:author_id/books`)
- Work with all CRUD actions (index, show, new, create, edit, update, destroy)

**Example:**

```bash
# Visit /authors/1/books - shows only books by author #1
# Visit /authors/1/books/new - creates a book for author #1
# Visit /authors/1/books/5 - shows book #5 (scoped to author #1)
```

**No controller changes needed!** The CrudController automatically:
- Detects the parent from route parameters (`:author_id`)
- Scopes all queries to the parent association
- Builds new records with the parent relationship
- Generates correct polymorphic paths for nested routes

You can also combine nested routes with non-nested routes:

```ruby
resources :authors do
  resources :books  # Nested: /authors/:author_id/books
end
resources :books    # Non-nested: /books
```

Both will work with the same `BooksController` - the framework automatically detects whether you're using a nested route based on the presence of parent parameters.

## Comparison with Rails Scaffold

| Feature | Rails Scaffold | CRUD Generator |
|---------|---------------|----------------|
| Model | ✅ | ✅ |
| Migration | ✅ | ✅ |
| Controller | ✅ Full | ✅ Empty (inherits) |
| Views | ✅ 7 files | ❌ Shared views |
| Tests | ✅ | ❌ |
| Resource Config | ❌ | ✅ |
| Styling | ❌ Basic | ✅ Tailwind |
| File Uploads | ❌ | ✅ Auto-detect |
| Namespaced Models | ⚠️ Manual | ✅ Automatic |
| Nested Routes | ⚠️ Manual | ✅ Automatic |
| Search & Filter | ❌ | ✅ Built-in |

## Tips

1. **Order matters**: Put the most important fields first in `table_fields` - they'll appear first in tables
2. **Exclude sensitive fields**: Don't include passwords or tokens in `table_fields`
3. **Customize per_page**: Adjust based on your data - use smaller values for image-heavy resources
4. **Override when needed**: You can override any CrudController method in your controller if you need custom behavior
