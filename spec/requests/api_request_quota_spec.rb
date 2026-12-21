require "rails_helper"

RSpec.describe "API request quota", type: :request do
  let(:password) { "Password123!" }
  let(:user) { create(:user, password: password, password_confirmation: password) }
  let(:org) { create(:organization, name: "Quota Org", slug: "quota-org", api_request_limit: 2) }
  let!(:membership) { create(:membership, :owner, user: user, organization: org) }

  def api_key_for(organization:, actor:, scopes: "read")
    _rec, raw = ApiKey.issue!(organization: organization, created_by: actor, name: "Q #{SecureRandom.hex(2)}", scopes: scopes)
    raw
  end

  it "returns 429 when monthly API request quota is exceeded" do
    token = api_key_for(organization: org, actor: user)

    get "/api/v1/me", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok)
    get "/api/v1/me", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok)

    get "/api/v1/me", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:too_many_requests)
    body = JSON.parse(response.body)
    expect(body["error"]).to eq("api_request_limit_reached")
    expect(response.headers["Retry-After"]).to eq("3600")
  end

  it "does not block another organization when one org exhausts its quota" do
    other_org = create(:organization, name: "Other Org", slug: "other-org", api_request_limit: 100)
    create(:membership, :owner, user: user, organization: other_org)

    exhausted_token = api_key_for(organization: org, actor: user)
    other_token = api_key_for(organization: other_org, actor: user)

    2.times { get "/api/v1/me", headers: { "Authorization" => "Bearer #{exhausted_token}" } }
    get "/api/v1/me", headers: { "Authorization" => "Bearer #{exhausted_token}" }
    expect(response).to have_http_status(:too_many_requests)

    get "/api/v1/me", headers: { "Authorization" => "Bearer #{other_token}" }
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body.dig("data", "organization", "id")).to eq(other_org.id)
  end
end
