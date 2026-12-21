# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Quota concurrency", type: :integration do
  self.use_transactional_tests = false if respond_to?(:use_transactional_tests=)
  self.use_transactional_fixtures = false if respond_to?(:use_transactional_fixtures=)

  let(:password) { "Password!12345" }

  it "does not allow project creation to exceed org limit under concurrent requests" do
    owner = create(:user, password: password, password_confirmation: password)
    org = create(:organization, plan_key: "free", project_limit: 1, seat_limit: 3)
    create(:membership, :owner, organization: org, user: owner)

    ready = Queue.new
    go = Queue.new

    threads = 2.times.map do |i|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          go.pop
          created = false
          Organization.transaction do
            org_locked = Organization.lock.find(org.id)
            unless org_locked.at_project_limit?
              project = org_locked.projects.new(name: "Concurrent #{i}", description: "t", status: "active", created_by: owner)
              created = project.save!
            end
          end
          created
        end
      end
    end

    2.times { ready.pop }
    2.times { go << true }

    results = threads.map(&:value)
    expect(results.count(true)).to eq(1)
    expect(org.reload.projects.count).to eq(1)
  ensure
    if defined?(org) && org
      Project.where(organization_id: org.id).delete_all
      Membership.where(organization_id: org.id).delete_all
      AuditEvent.where(organization_id: org.id).delete_all
      Subscription.where(organization_id: org.id).delete_all
      Organization.where(id: org.id).delete_all
    end
    if defined?(owner) && owner && !AuditEvent.where(actor_id: owner.id).exists?
      owner.delete
    end
  end
end
