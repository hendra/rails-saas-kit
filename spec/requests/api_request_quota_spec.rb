require "rails_helper"

RSpec.describe "API request quota", type: :request do
  let(:password) { "Password123!" }
  let(:user) { create(:user, password: password, password_confirmation: password) }
  let(:org) { create(:organization, name: "Quota Org", slug: "quota-org", api_request_limit: 2) }
  let!(:membership) { create(:membership, :owner, user: user, organization: org) }

  def api_key(scopes: "read")
    _rec, raw = ApiKey.issue!(organization: org, created_by: user, name: "Q #{SecureRandom.hex(2)}", scopes: scopes)
    raw
  end

  it "returns 429 when monthly API request quota is exceeded" do
    token = api_key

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
end
