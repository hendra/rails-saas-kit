# frozen_string_literal: true

require "rails_helper"
require "rails/generators"
require Rails.root.join("lib/generators/tenant_resource/tenant_resource_generator")

RSpec.describe TenantResourceGenerator, type: :generator do
  it "generates tenant-scoped model, policy, migration, and specs that parse as Ruby" do
    Dir.mktmpdir("tenant-resource-gen") do |dir|
      %w[db/migrate app/models app/policies spec/requests spec/models].each do |p|
        FileUtils.mkdir_p(File.join(dir, p))
      end

      described_class.start([ "Widget", "name:string", "description:text" ], destination_root: dir)

      migration = Dir[File.join(dir, "db/migrate/*_create_widgets.rb")].first
      model = File.join(dir, "app/models/widget.rb")
      policy = File.join(dir, "app/policies/widget_policy.rb")
      request_spec = File.join(dir, "spec/requests/widgets_tenant_isolation_spec.rb")
      model_spec = File.join(dir, "spec/models/widget_spec.rb")

      [ migration, model, policy, request_spec, model_spec ].each do |path|
        expect(File).to exist(path), "expected #{path} to exist"
        content = File.read(path)
        expect { RubyVM::InstructionSequence.compile(content) }.not_to raise_error, "Ruby parse failed for #{path}: #{content}"
      end

      migration_content = File.read(migration)
      expect(migration_content).to include("t.references :organization, null: false, foreign_key: true")
      expect(migration_content).to include("add_index :widgets, [ :organization_id, :created_at ]")

      model_content = File.read(model)
      expect(model_content).to include("include TenantOwned")
      # TenantOwned provides belongs_to :organization + tenant scope/validation.

      policy_content = File.read(policy)
      expect(policy_content).to include("class WidgetPolicy < ApplicationPolicy")
      expect(policy_content).to include("scope.where(organization_id: ctx.organization.id)")

      expect(File.read(request_spec)).to include("tenant isolation")
    end
  end
end
