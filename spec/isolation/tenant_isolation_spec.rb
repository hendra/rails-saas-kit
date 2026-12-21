require "rails_helper"

RSpec.describe "Tenant isolation", type: :request do
  let(:password) { "Password123!" }
  let(:user_a) { create(:user, password: password, password_confirmation: password) }
  let(:user_b) { create(:user, password: password, password_confirmation: password) }
  let(:org_a) { create(:organization, name: "Org A", slug: "org-a") }
  let(:org_b) { create(:organization, name: "Org B", slug: "org-b") }
  let!(:membership_a) { create(:membership, user: user_a, organization: org_a, role: "owner") }
  let!(:membership_b) { create(:membership, user: user_b, organization: org_b, role: "owner") }
  let!(:project_a) { create(:project, organization: org_a, created_by: user_a, name: "A Secret") }
  let!(:project_b) { create(:project, organization: org_b, created_by: user_b, name: "B Secret") }

  def login_as(user)
    post user_session_path, params: { user: { email: user.email, password: password } }
    expect(response).to redirect_to(authenticated_root_path).or redirect_to(dashboard_path)
  end

  it "does not list another organization's projects" do
    login_as(user_a)
    get projects_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("A Secret")
    expect(response.body).not_to include("B Secret")
  end

  it "does not show another organization's project by id" do
    login_as(user_a)
    get project_path(project_b)
    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)
  end

  it "does not update another organization's project by id" do
    login_as(user_a)
    patch project_path(project_b), params: { project: { name: "Hacked" } }
    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)
    expect(project_b.reload.name).to eq("B Secret")
  end

  it "does not delete another organization's project by id" do
    login_as(user_a)
    delete project_path(project_b)
    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)
    expect(Project.exists?(project_b.id)).to be(true)
  end

  it "scopes API access to the API key's organization" do
    raw = "rsk_test_#{SecureRandom.hex(16)}"
    ApiKey.create!(
      organization: org_a,
      created_by: user_a,
      name: "A Key",
      token_prefix: raw[0, 12],
      token_digest: Digest::SHA256.hexdigest(raw),
      scopes: "read,write"
    )

    get "/api/v1/projects", headers: { "Authorization" => "Bearer #{raw}" }
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    names = body.fetch("data").map { |p| p["name"] }
    expect(names).to include("A Secret")
    expect(names).not_to include("B Secret")
  end

  it "does not allow API key from org A to access org B project" do
    raw = "rsk_test_#{SecureRandom.hex(16)}"
    ApiKey.create!(
      organization: org_a,
      created_by: user_a,
      name: "A Key",
      token_prefix: raw[0, 12],
      token_digest: Digest::SHA256.hexdigest(raw),
      scopes: "read,write"
    )

    get "/api/v1/projects/#{project_b.id}", headers: { "Authorization" => "Bearer #{raw}" }
    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)
  end

  it "enforces tenant match at model/DB level for tasks" do
    expect {
      Task.create!(organization: org_a, project: project_b, title: "Cross-tenant")
    }.to raise_error(ActiveRecord::RecordInvalid, /Project must belong to the same organization|Organization does not match/)
  end
end
