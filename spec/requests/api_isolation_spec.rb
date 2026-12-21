require "rails_helper"

RSpec.describe "API tenant isolation", type: :request do
  let(:password) { "Password123!" }
  let(:user_a) { create(:user, password: password, password_confirmation: password) }
  let(:user_b) { create(:user, password: password, password_confirmation: password) }
  let(:org_a) { create(:organization, name: "Org A", slug: "org-a-api") }
  let(:org_b) { create(:organization, name: "Org B", slug: "org-b-api") }
  let!(:membership_a) { create(:membership, user: user_a, organization: org_a, role: "owner") }
  let!(:membership_b) { create(:membership, user: user_b, organization: org_b, role: "owner") }
  let!(:project_b) { create(:project, organization: org_b, created_by: user_b, name: "B Secret") }

  def api_key_for(user, org, scopes: "read,write")
    raw = "rsk_test_#{SecureRandom.hex(16)}"
    ApiKey.create!(
      organization: org,
      created_by: user,
      name: "Key #{SecureRandom.hex(4)}",
      token_prefix: raw[0, 12],
      token_digest: Digest::SHA256.hexdigest(raw),
      scopes: scopes
    )
    raw
  end

  it "rejects cross-tenant API update" do
    token = api_key_for(user_a, org_a)
    patch "/api/v1/projects/#{project_b.id}",
      params: { project: { name: "Hacked" } }.to_json,
      headers: { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }

    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)
    expect(project_b.reload.name).to eq("B Secret")
  end

  it "rejects cross-tenant API delete" do
    token = api_key_for(user_a, org_a)
    delete "/api/v1/projects/#{project_b.id}",
      headers: { "Authorization" => "Bearer #{token}" }

    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)
    expect(Project.exists?(project_b.id)).to be(true)
  end

  it "rejects API key from suspended organization" do
    org_a.update!(status: "suspended")
    token = api_key_for(user_a, org_a)

    get "/api/v1/projects", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:forbidden)
    body = JSON.parse(response.body)
    expect(body["error"]).to eq("organization_suspended")
  end

  it "rejects write with read-only key" do
    token = api_key_for(user_a, org_a, scopes: "read")
    post "/api/v1/projects",
      params: { project: { name: "Nope" } }.to_json,
      headers: { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }

    expect(response).to have_http_status(:forbidden)
  end
end
