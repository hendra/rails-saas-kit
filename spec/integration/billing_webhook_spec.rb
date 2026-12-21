require "rails_helper"

RSpec.describe "Billing webhooks", type: :request do
  let(:organization) { create(:organization, plan_key: "free", subscription_status: "inactive") }
  let!(:subscription) { Subscription.create!(organization: organization, plan_key: "free", status: "inactive", provider: "fake") }
  let(:secret) { "test_secret" }

  before do
    allow(Rails.configuration.x).to receive(:billing_webhook_secret).and_return(secret)
    allow(Rails.configuration.x).to receive(:billing_adapter).and_return("fake")
  end

  def post_webhook(payload, signature: nil)
    body = payload.to_json
    sig = signature || OpenSSL::HMAC.hexdigest("SHA256", secret, body)
    post "/webhooks/billing/fake", params: body, headers: { "CONTENT_TYPE" => "application/json", "X-Billing-Signature" => sig }
  end

  it "rejects invalid signatures" do
    post_webhook({ id: "evt_1", type: "subscription.active", data: { organization_id: organization.id, plan_key: "pro" } }, signature: "bad")
    expect(response).to have_http_status(:bad_request)
    expect(organization.reload.plan_key).to eq("free")
  end

  it "processes a valid subscription activation idempotently" do
    payload = { id: "evt_2", type: "subscription.active", data: { organization_id: organization.id, plan_key: "pro", status: "active" } }

    post_webhook(payload)
    expect(response).to have_http_status(:ok)
    expect(organization.reload.plan_key).to eq("pro")
    expect(organization.subscription_status).to eq("active")

    post_webhook(payload)
    expect(response).to have_http_status(:ok)
    expect(BillingEvent.where(provider: "fake", provider_event_id: "evt_2").count).to eq(1)
  end

  it "ignores unknown-organization events without persisting tenant-ambiguous rows" do
    payload = { id: "evt_unknown", type: "subscription.active", data: { organization_id: 999999999, plan_key: "pro", status: "active" } }

    post_webhook(payload)
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["status"]).to eq("ignored")
    expect(BillingEvent.where(provider_event_id: "evt_unknown")).to be_none
  end

  it "creates an in-app billing notification for org admins when processed" do
    owner = create(:user)
    create(:membership, :owner, user: owner, organization: organization)
    payload = { id: "evt_notify", type: "subscription.active", data: { organization_id: organization.id, plan_key: "pro", status: "active" } }

    expect {
      post_webhook(payload)
    }.to change { Notification.where(organization: organization, user: owner, kind: "billing.subscription.active").count }.by(1)

    expect(response).to have_http_status(:ok)
    note = Notification.find_by!(organization: organization, user: owner, kind: "billing.subscription.active")
    expect(note.title).to include("Billing update")
  end

  it "ignores stale out-of-order events when timestamps are present" do
    newer = {
      id: "evt_newer", type: "subscription.active", occurred_at: Time.current.iso8601,
      data: { organization_id: organization.id, plan_key: "pro", status: "active", occurred_at: Time.current.iso8601 }
    }
    post_webhook(newer)
    expect(response).to have_http_status(:ok)
    expect(organization.reload.plan_key).to eq("pro")

    older = {
      id: "evt_older", type: "subscription.canceled", occurred_at: 10.minutes.ago.iso8601,
      data: { organization_id: organization.id, plan_key: "free", status: "canceled", occurred_at: 10.minutes.ago.iso8601 }
    }
    post_webhook(older)
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["status"]).to eq("ignored_stale")
    expect(organization.reload.plan_key).to eq("pro")
    expect(organization.subscription_status).to eq("active")
    expect(BillingEvent.find_by(provider_event_id: "evt_older").status).to eq("ignored_stale")
  end
end
