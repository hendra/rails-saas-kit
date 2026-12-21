require "rails_helper"

RSpec.describe "Quota enforcement", type: :request do
  let(:password) { "Password123!" }
  let(:owner) { create(:user, password: password, password_confirmation: password) }
  let(:organization) { create(:organization, plan_key: "free", project_limit: 1, seat_limit: 3) }
  let!(:owner_membership) { create(:membership, :owner, user: owner, organization: organization) }

  before { sign_in owner }

  it "blocks project creation when organization project limit is reached (UI)" do
    create(:project, organization: organization, created_by: owner, name: "Existing")

    expect {
      post projects_path, params: { project: { name: "Over limit", description: "x", status: "active" } }
    }.not_to change(Project, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Project limit reached")
  end

  it "blocks project creation when organization project limit is reached (API)" do
    create(:project, organization: organization, created_by: owner, name: "Existing")
    _api_key, raw = ApiKey.issue!(organization: organization, created_by: owner, name: "test", scopes: "read,write")

    expect {
      post "/api/v1/projects", params: { project: { name: "API Over limit", description: "x", status: "active" } },
           headers: { "Authorization" => "Bearer #{raw}" }
    }.not_to change(Project, :count)

    expect(response).to have_http_status(:unprocessable_content)
    body = JSON.parse(response.body)
    expect(body["error"]).to eq("project_limit_reached")
  end

  it "allows project creation within limit" do
    expect {
      post projects_path, params: { project: { name: "Allowed", description: "ok", status: "active" } }
    }.to change(Project, :count).by(1)

    expect(response).to redirect_to(project_path(Project.order(:created_at).last))
  end
end
