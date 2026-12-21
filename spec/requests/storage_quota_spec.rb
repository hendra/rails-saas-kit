require "rails_helper"

RSpec.describe "Storage quota enforcement", type: :request do
  let(:password) { "Password123!" }
  let(:owner) { create(:user, password: password, password_confirmation: password) }
  let(:organization) { create(:organization, plan_key: "free", project_limit: 10, storage_limit_bytes: 10) }
  let!(:owner_membership) { create(:membership, :owner, user: owner, organization: organization) }

  before { sign_in owner }

  it "rejects project creation when attachment would exceed org storage limit (UI)" do
    file = Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/sample.txt"), "text/plain")

    expect {
      post projects_path, params: { project: { name: "Too big", description: "x", status: "active", files: [ file ] } }
    }.not_to change(Project, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("storage limit").or include("Storage limit")
  end

  it "rejects project update when new attachment would exceed org storage limit (UI)" do
    project = create(:project, organization: organization, created_by: owner, name: "Ok")
    file = Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/sample.txt"), "text/plain")

    patch project_path(project), params: { project: { files: [ file ] } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("storage limit").or include("Storage limit")
    expect(project.reload.files).not_to be_attached
  end
end
