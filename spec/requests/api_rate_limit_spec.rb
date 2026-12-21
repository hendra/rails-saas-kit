require "rails_helper"

RSpec.describe "API rate limiting", type: :request do
  let(:password) { "Password123!" }
  let(:user) { create(:user, password: password, password_confirmation: password) }
  let(:org) { create(:organization, name: "Rate Org", slug: "rate-org") }
  let!(:membership) { create(:membership, :owner, user: user, organization: org) }

  def api_key(scopes: "read")
    _rec, raw = ApiKey.issue!(organization: org, created_by: user, name: "Rate #{SecureRandom.hex(2)}", scopes: scopes)
    raw
  end

  it "returns 429 when per-credential endpoint limit is exceeded" do
    token = api_key
    cache = ActiveSupport::Cache::MemoryStore.new
    allow(Rails).to receive(:cache).and_return(cache)

    last_response = nil
    301.times do
      get "/api/v1/me", headers: { "Authorization" => "Bearer #{token}" }
      last_response = response
      break if response.status == 429
    end

    expect(last_response).to have_http_status(:too_many_requests)
    body = JSON.parse(last_response.body)
    expect(body["error"]).to eq("rate_limited")
    expect(last_response.headers["Retry-After"]).to eq("60")
  end
end
