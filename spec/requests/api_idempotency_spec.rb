require "rails_helper"

RSpec.describe "API idempotency", type: :request do
  let(:password) { "Password123!" }
  let(:user_a) { create(:user, password: password, password_confirmation: password) }
  let(:user_b) { create(:user, password: password, password_confirmation: password) }
  let(:org_a) { create(:organization, name: "Org A", slug: "org-a-idem") }
  let(:org_b) { create(:organization, name: "Org B", slug: "org-b-idem") }
  let!(:membership_a) { create(:membership, user: user_a, organization: org_a, role: "owner") }
  let!(:membership_b) { create(:membership, user: user_b, organization: org_b, role: "owner") }

  def api_key_for(user, org, scopes: "read,write")
    _key, raw = ApiKey.issue!(organization: org, created_by: user, name: "Key #{SecureRandom.hex(4)}", scopes: scopes)
    raw
  end

  def post_project(token, name:, idem_key: nil)
    headers = { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }
    headers["Idempotency-Key"] = idem_key if idem_key
    post "/api/v1/projects", params: { project: { name: name } }.to_json, headers: headers
  end

  it "replays the same response for the same key and payload without duplicating the project" do
    token = api_key_for(user_a, org_a)
    idem = "idem-#{SecureRandom.hex(8)}"

    expect {
      post_project(token, name: "Idem Project", idem_key: idem)
    }.to change(Project, :count).by(1)
    expect(response).to have_http_status(:created)
    first_body = JSON.parse(response.body)

    expect {
      post_project(token, name: "Idem Project", idem_key: idem)
    }.not_to change(Project, :count)
    expect(response).to have_http_status(:created)
    expect(JSON.parse(response.body)).to eq(first_body)

    expect(IdempotencyKey.where(organization: org_a, key: idem).count).to eq(1)
  end

  it "returns conflict for same key with different payload" do
    token = api_key_for(user_a, org_a)
    idem = "idem-#{SecureRandom.hex(8)}"

    post_project(token, name: "Original", idem_key: idem)
    expect(response).to have_http_status(:created)

    post_project(token, name: "Different", idem_key: idem)
    expect(response).to have_http_status(:conflict)
    body = JSON.parse(response.body)
    expect(body["error"]).to eq("idempotency_key_conflict")
    expect(Project.where(organization: org_a, name: "Different").count).to eq(0)
  end

  it "scopes idempotency keys to organization" do
    token_a = api_key_for(user_a, org_a)
    token_b = api_key_for(user_b, org_b)
    idem = "shared-key-#{SecureRandom.hex(4)}"

    post_project(token_a, name: "A project", idem_key: idem)
    expect(response).to have_http_status(:created)

    post_project(token_b, name: "B project", idem_key: idem)
    expect(response).to have_http_status(:created)

    expect(Project.where(organization: org_a, name: "A project").count).to eq(1)
    expect(Project.where(organization: org_b, name: "B project").count).to eq(1)
    expect(IdempotencyKey.where(key: idem).count).to eq(2)
  end
end
