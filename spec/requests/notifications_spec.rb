# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Notifications", type: :request do
  let(:password) { "Password123!" }
  let(:user) { create(:user, password: password, password_confirmation: password) }
  let(:other_user) { create(:user, password: password, password_confirmation: password) }
  let(:org) { create(:organization, name: "Notif Org", slug: "notif-org") }
  let(:other_org) { create(:organization, name: "Other Notif Org", slug: "other-notif-org") }

  before do
    create(:membership, :owner, user: user, organization: org)
    create(:membership, :member, user: other_user, organization: org)
    create(:membership, :owner, user: other_user, organization: other_org)
    sign_in user, scope: :user
  end

  def select_org(organization)
    post switch_organization_path(organization)
    expect(response).to redirect_to(dashboard_path)
  end

  it "lists only current user's notifications for current org" do
    mine = create(:notification, organization: org, user: user, title: "Mine")
    create(:notification, organization: org, user: other_user, title: "Other user")
    create(:notification, organization: other_org, user: other_user, title: "Other org")

    select_org(org)
    get notifications_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Mine")
    expect(response.body).not_to include("Other user")
    expect(response.body).not_to include("Other org")
    expect(mine.reload).to be_present
  end

  it "marks a notification as read" do
    n = create(:notification, organization: org, user: user, title: "Unread", read_at: nil)
    select_org(org)

    post mark_read_notification_path(n)

    expect(response).to redirect_to(notifications_path)
    expect(n.reload.read_at).to be_present
  end

  it "does not allow marking another user's notification as read" do
    theirs = create(:notification, organization: org, user: other_user, title: "Theirs", read_at: nil)
    select_org(org)

    post mark_read_notification_path(theirs)

    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)
    expect(theirs.reload.read_at).to be_nil
  end

  it "marks all as read only for current user in current org" do
    mine1 = create(:notification, organization: org, user: user, read_at: nil)
    mine2 = create(:notification, organization: org, user: user, read_at: nil)
    theirs = create(:notification, organization: org, user: other_user, read_at: nil)
    other_org_note = create(:notification, organization: other_org, user: other_user, read_at: nil)
    select_org(org)

    post mark_all_read_notifications_path

    expect(response).to redirect_to(notifications_path)
    expect(mine1.reload.read_at).to be_present
    expect(mine2.reload.read_at).to be_present
    expect(theirs.reload.read_at).to be_nil
    expect(other_org_note.reload.read_at).to be_nil
  end
end
