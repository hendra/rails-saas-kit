require "rails_helper"

RSpec.describe "API pagination and filtering", type: :request do
  let(:password) { "Password123!" }
  let(:user) { create(:user, password: password, password_confirmation: password) }
  let(:org) { create(:organization, name: "Org API", slug: "org-api-page") }
  let!(:membership) { create(:membership, user: user, organization: org, role: "owner") }

  def api_key(scopes: "read,write")
    _rec, raw = ApiKey.issue!(organization: org, created_by: user, name: "Key #{SecureRandom.hex(3)}", scopes: scopes)
    raw
  end

  it "paginates and filters projects" do
    create(:project, organization: org, created_by: user, name: "Alpha", status: "active")
    create(:project, organization: org, created_by: user, name: "Beta", status: "active")
    create(:project, organization: org, created_by: user, name: "Gamma", status: "archived")

    token = api_key(scopes: "read")
    get "/api/v1/projects", params: { status: "active", per_page: 1, page: 1 }, headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["data"].size).to eq(1)
    expect(body["meta"]).to include("page" => 1, "per_page" => 1, "total" => 2, "total_pages" => 2)
    expect(body["data"].first["status"]).to eq("active")

    get "/api/v1/projects", params: { q: "Gam" }, headers: { "Authorization" => "Bearer #{token}" }
    body = JSON.parse(response.body)
    expect(body["data"].map { |p| p["name"] }).to eq([ "Gamma" ])
  end

  it "paginates tasks within a scoped project" do
    project = create(:project, organization: org, created_by: user, name: "P1")
    other_org = create(:organization, name: "Other", slug: "other-org-page")
    other_user = create(:user, password: password, password_confirmation: password)
    create(:membership, user: other_user, organization: other_org, role: "owner")
    other_project = create(:project, organization: other_org, created_by: other_user, name: "P2")
    create(:task, organization: org, project: project, title: "T1", status: "todo")
    create(:task, organization: org, project: project, title: "T2", status: "done")
    create(:task, organization: other_org, project: other_project, title: "Other T", status: "todo")

    token = api_key(scopes: "read")
    get "/api/v1/projects/#{project.id}/tasks", params: { status: "todo", per_page: 10 }, headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["data"].map { |t| t["title"] }).to eq([ "T1" ])
    expect(body["meta"]["total"]).to eq(1)
  end
end
