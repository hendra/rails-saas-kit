# frozen_string_literal: true

require "rails_helper"
require "tenantguard"
require "fileutils"
require "tmpdir"

RSpec.describe "TenantGuard negative fixture", type: :integration do
  it "detects intentionally unsafe unscoped controller patterns" do
    Dir.mktmpdir("tenantguard-negative-fixture") do |dir|
      controller_dir = File.join(dir, "app", "controllers")
      FileUtils.mkdir_p(controller_dir)
      fixture = Rails.root.join("spec/fixtures/tenantguard_unsafe/unsafe_projects_controller.rb")
      FileUtils.cp(fixture, File.join(controller_dir, "unsafe_projects_controller.rb"))

      config = TenantGuard::Configuration.new
      config.protected_models = %w[Project Task Membership Invitation]
      config.tenant_column = :organization_id
      config.excluded_paths = []

      result = TenantGuard::Runner.new(config: config).scan(path: dir, exclude: [])

      expect(result.scanned_files.size).to eq(1)
      rule_ids = result.findings.map(&:rule_id)
      severities = result.findings.map { |f| f.severity.to_s.downcase }

      expect(rule_ids).to include("TG001")
      expect(severities).to include("high")
      # Sanity: it must not be a clean scan.
      expect(result.findings).not_to be_empty
    end
  end
end
