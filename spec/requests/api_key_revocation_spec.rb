require "rails_helper"

RSpec.describe "API key revocation", type: :request do
  let(:password) { "Password123!" }
  let(:owner) { create(:user, password: password, password_confirmation: password) }
  let(:org) { create(:organization) }
  let!(:membership) { create(:membership, :owner, user: owner, organization: org) }

  def issue_raw_key(org:, user:, scopes: "read,write")
    raw = "rsk_test_#{SecureRandom.hex(16)}"
    ApiKey.create!(
      organization: org,
      created_by: user,
      name: "Key #{SecureRandom.hex(4)}",
      token_prefix: raw[0, 12],
      token_digest: Digest::SHA256.hexdigest(raw),
      scopes: scopes
    )
    [ raw, ApiKey.last ]
  end

  it "revokes key and blocks subsequent API use" do
    raw, key = issue_raw_key(org: org, user: owner)

    get "/api/v1/projects", headers: { "Authorization" => "Bearer #{raw}" }
    expect(response).to have_http_status(:ok)

    sign_in owner
    post switch_organization_path(org)
    delete organization_api_key_path(org, key)
    expect(response).to redirect_to(organization_api_keys_path(org))
    expect(key.reload.revoked_at).to be_present

    get "/api/v1/projects", headers: { "Authorization" => "Bearer #{raw}" }
    expect(response).to have_http_status(:unauthorized)
  end

  it "does not allow revoking another org's key" do
    other_org = create(:organization)
    other_owner = create(:user)
    create(:membership, :owner, user: other_owner, organization: other_org)
    _raw, other_key = issue_raw_key(org: other_org, user: other_owner)

    sign_in owner
    post switch_organization_path(org)
    # direct ID substitution against own org context should not find/revoke other org key
    delete organization_api_key_path(org, other_key)

    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden).or redirect_to(root_path)
    expect(other_key.reload.revoked_at).to be_nil
  end
end
