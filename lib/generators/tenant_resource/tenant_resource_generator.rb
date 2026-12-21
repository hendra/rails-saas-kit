# frozen_string_literal: true

require "rails/generators"
require "rails/generators/named_base"

# Generates a tenant-scoped resource with organization ownership, policy, and specs.
# Usage:
#   bin/rails generate tenant_resource Widget name:string description:text
class TenantResourceGenerator < Rails::Generators::NamedBase
  include Rails::Generators::Migration

  source_root File.expand_path("templates", __dir__)
  argument :attributes, type: :array, default: [], banner: "field:type field:type"

  def self.next_migration_number(dirname)
    next_migration_number = current_migration_number(dirname) + 1
    ActiveRecord::Migration.next_migration_number(next_migration_number)
  end

  def create_migration_file
    migration_template "migration.rb.tt", "db/migrate/create_#{table_name}.rb"
  end

  def create_model_file
    template "model.rb.tt", "app/models/#{file_name}.rb"
  end

  def create_policy_file
    template "policy.rb.tt", "app/policies/#{file_name}_policy.rb"
  end

  def create_request_spec
    template "request_spec.rb.tt", "spec/requests/#{plural_file_name}_tenant_isolation_spec.rb"
  end

  def create_model_spec
    template "model_spec.rb.tt", "spec/models/#{file_name}_spec.rb"
  end

  def print_next_steps
    say ""
    say "Tenant-scoped resource generated.", :green
    say "Next steps:"
    say "  1. Add route: resources :#{plural_name} (inside authenticated area) and/or API v1 resource."
    say "  2. Add controller with `before_action :authenticate_user!` and `authorize`/`policy_scope`."
    say "  3. Add policy_scope usage in all queries; never use #{class_name}.unscoped in tenant flows."
    say "  4. Add entitlement/quota checks if this resource is plan-limited."
    say "  5. Run: bin/rails db:migrate && bundle exec rspec spec/models/#{file_name}_spec.rb spec/requests/#{plural_file_name}_tenant_isolation_spec.rb"
  end

  private

  def migration_version
    "[#{ActiveRecord::Migration.current_version}]"
  end

  def attributes_with_index
    attributes
  end
end
