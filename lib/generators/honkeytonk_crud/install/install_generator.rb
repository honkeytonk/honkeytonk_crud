require "rails/generators"

module HonkeytonkCrud
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      desc "Configures Tailwind CSS v4 to include HonkeytonkCRUD gem views"

      def configure_tailwind
        # Tailwind CSS v4 uses @source directives in CSS files instead of config files
        tailwind_css_path = find_tailwind_css_file

        if tailwind_css_path
          say "Configuring Tailwind CSS v4 to include HonkeytonkCRUD gem views...", :green
          configure_tailwind_v4(tailwind_css_path)
        else
          say "Tailwind CSS file not found.", :yellow
          say "Please manually add this line to your Tailwind CSS file (app/assets/stylesheets/application.tailwind.css):", :yellow
          say "  @source '../../vendor/bundle/ruby/*/gems/honkeytonk_crud-*/app/views/**/*.{html,html.erb,erb}';", :yellow
        end
      end

      private

      def find_tailwind_css_file
        # Common locations for Tailwind CSS files in Rails
        possible_paths = [
          Rails.root.join("app/assets/stylesheets/application.tailwind.css"),
          Rails.root.join("app/assets/stylesheets/application.css"),
          Rails.root.join("app/assets/stylesheets/tailwind.css"),
          Rails.root.join("app/assets/tailwind/application.css")
        ]

        possible_paths.find { |path| File.exist?(path) && File.read(path).include?("@tailwind") }
      end

      def configure_tailwind_v4(css_path)
        content = File.read(css_path)

        # Check if gem path is already included
        if content.include?("honkeytonk_crud") || content.match?(/@source.*honkeytonk_crud/)
          say "HonkeytonkCRUD views already configured in Tailwind CSS", :yellow
          return
        end

        # Get the actual gem path
        gem_path = get_gem_views_path(css_path)

        # Add @source directive for the gem's views
        # Insert after existing @source directives or after @import "tailwindcss"
        gem_source = "@source '#{gem_path}';"

        if content.match?(/@source/)
          # Add after existing @source directives
          updated_content = content.sub(
            /((?:@source\s+[^\n]+\n)+)/,
            "\\1#{gem_source}\n"
          )
        elsif content.match?(/@import\s+["']tailwindcss["']/)
          # Add after @import "tailwindcss"
          updated_content = content.sub(
            /(@import\s+["']tailwindcss["'];?\n)/,
            "\\1#{gem_source}\n"
          )
        else
          # Add at the beginning
          updated_content = "#{gem_source}\n#{content}"
        end

        File.write(css_path, updated_content)
        say "Successfully added HonkeytonkCRUD views to Tailwind CSS!", :green
        say "File updated: #{css_path.relative_path_from(Rails.root)}", :green
        say "Gem views path: #{gem_path}", :green
      end

      def get_gem_views_path(css_path)
        # Get the absolute path to the honkeytonk_crud gem
        begin
          gem_spec = Gem::Specification.find_by_name('honkeytonk_crud')
          gem_root = Pathname.new(gem_spec.gem_dir)
          gem_views = gem_root.join('app/views')

          # Calculate relative path from CSS file to gem views
          css_dir = Pathname.new(css_path).dirname
          relative_path = gem_views.relative_path_from(css_dir)

          "#{relative_path}/**/*.{html,html.erb,erb}"
        rescue Gem::MissingSpecError
          # Fallback: If gem not found via Gem::Specification, try to find it in the load path
          load_path_entry = $LOAD_PATH.find { |path| path.include?('honkeytonk_crud') }
          if load_path_entry
            gem_root = Pathname.new(load_path_entry).parent
            gem_views = gem_root.join('app/views')
            css_dir = Pathname.new(css_path).dirname
            relative_path = gem_views.relative_path_from(css_dir)
            "#{relative_path}/**/*.{html,html.erb,erb}"
          else
            # Last resort: Use a glob pattern that might work
            say "Warning: Could not determine exact gem path. Using pattern-based path.", :yellow
            "../../**/honkeytonk_crud*/app/views/**/*.{html,html.erb,erb}"
          end
        end
      end
    end
  end
end
