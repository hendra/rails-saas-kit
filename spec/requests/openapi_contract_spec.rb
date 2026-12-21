require "rails_helper"
require "yaml"

RSpec.describe "OpenAPI contract", type: :request do
  let(:password) { "Password123!" }
  let(:user) { create(:user, password: password, password_confirmation: password) }
  let(:org) { create(:organization, name: "OpenAPI Org", slug: "openapi-org") }
  let!(:membership) { create(:membership, user: user, organization: org, role: "owner") }
  let(:spec_path) { Rails.root.join("docs/api/openapi.yaml") }
  let(:openapi) { YAML.safe_load_file(spec_path, aliases: true) }

  def api_key(scopes: "read,write")
    _rec, raw = ApiKey.issue!(organization: org, created_by: user, name: "Key #{SecureRandom.hex(3)}", scopes: scopes)
    raw
  end

  it "is a valid OpenAPI 3 document with required paths" do
    expect(openapi["openapi"]).to start_with("3.")
    expect(openapi.dig("info", "title")).to be_present
    expect(openapi["paths"].keys).to include(
      "/api/v1/me",
      "/api/v1/projects",
      "/api/v1/projects/{id}",
      "/api/v1/projects/{project_id}/tasks",
      "/api/v1/projects/{project_id}/tasks/{id}"
    )
    expect(openapi.dig("components", "securitySchemes", "bearerAuth", "type")).to eq("http")
  end

  it "matches real responses for core project/task flows" do
    token = api_key(scopes: "read,write")
    auth = { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }

    # me
    get "/api/v1/me", headers: auth
    expect(response).to have_http_status(:ok)
    me = JSON.parse(response.body)
    expect(me.dig("data", "email")).to eq(user.email)
    expect(me.dig("data", "id")).to eq(user.id)
    expect(me.dig("data", "organization", "id")).to eq(org.id)
    expect(me.dig("data", "organization", "slug")).to eq(org.slug)
    expect(me.dig("data", "role")).to eq("owner")

    # create project
    post "/api/v1/projects", params: { project: { name: "Contract Project", description: "d" } }.to_json, headers: auth.merge("Idempotency-Key" => "openapi-1")
    expect(response).to have_http_status(:created)
    project = JSON.parse(response.body).fetch("data")
    expect(project).to include("id", "name", "status", "created_at", "updated_at")
    project_id = project.fetch("id")

    # list projects (paginated)
    get "/api/v1/projects", params: { per_page: 5, page: 1 }, headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok)
    list = JSON.parse(response.body)
    expect(list["data"]).to be_an(Array)
    expect(list["meta"]).to include("page", "per_page", "total", "total_pages")

    # create task
    post "/api/v1/projects/#{project_id}/tasks", params: { task: { title: "Contract Task", status: "todo" } }.to_json, headers: auth
    expect(response).to have_http_status(:created)
    task = JSON.parse(response.body).fetch("data")
    expect(task).to include("id", "project_id", "title", "status", "created_at")
    task_id = task.fetch("id")

    # list tasks
    get "/api/v1/projects/#{project_id}/tasks", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok)
    tlist = JSON.parse(response.body)
    expect(tlist["data"]).to be_an(Array)
    expect(tlist["meta"]).to include("total")

    # show/update/delete task
    get "/api/v1/projects/#{project_id}/tasks/#{task_id}", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok)
    patch "/api/v1/projects/#{project_id}/tasks/#{task_id}", params: { task: { status: "done" } }.to_json, headers: auth
    expect(response).to have_http_status(:ok)
    delete "/api/v1/projects/#{project_id}/tasks/#{task_id}", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:no_content)

    # delete project
    delete "/api/v1/projects/#{project_id}", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:no_content)
  end
end
