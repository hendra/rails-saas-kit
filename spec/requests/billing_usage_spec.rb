require "rails_helper"

RSpec.describe "Billing usage display", type: :request do
  let(:password) { "Password123!" }
  let(:owner) { create(:user, password: password, password_confirmation: password) }
  let(:organization) { create(:organization, plan_key: "free", seat_limit: 5, project_limit: 10, storage_limit_bytes: 1024, api_request_limit: 5000) }
  let!(:owner_membership) { create(:membership, :owner, user: owner, organization: organization) }

  before { sign_in owner }

  it "shows current plan usage for the organization" do
    create(:project, organization: organization, created_by: owner, name: "P1")

    get organization_billing_path(organization)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Usage")
    expect(response.body).to include("Members (active + pending invites)")
    expect(response.body).to include("Projects")
    expect(response.body).to include("Storage")
    expect(response.body).to include("API request limit (plan)")
    expect(response.body).to include("5,000")
  end
end
