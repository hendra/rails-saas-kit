# frozen_string_literal: true

require "rails_helper"

RSpec.describe DeliverNotificationJob, type: :job do
  include ActiveJob::TestHelper

  let(:org) { create(:organization) }
  let(:user) { create(:user) }
  let!(:membership) { create(:membership, :member, organization: org, user: user) }
  let!(:notification) { create(:notification, organization: org, user: user, title: "Hello", body: "World") }

  before do
    ActionMailer::Base.deliveries.clear
  end

  it "delivers a notification email" do
    expect {
      described_class.perform_now(notification_id: notification.id, organization_id: org.id, actor_id: user.id)
    }.to change { ActionMailer::Base.deliveries.size }.by(1)

    mail = ActionMailer::Base.deliveries.last
    expect(mail.to).to eq([ user.email ])
    expect(mail.subject).to include("Hello")
  end

  it "is a no-op when notification is missing (idempotent/safe retry)" do
    expect {
      described_class.perform_now(notification_id: "00000000-0000-0000-0000-000000000000", organization_id: org.id)
    }.not_to change { ActionMailer::Base.deliveries.size }
  end

  it "does not deliver to deactivated users" do
    user.update!(deactivated_at: Time.current)
    expect {
      described_class.perform_now(notification_id: notification.id, organization_id: org.id)
    }.not_to change { ActionMailer::Base.deliveries.size }
  end
end
