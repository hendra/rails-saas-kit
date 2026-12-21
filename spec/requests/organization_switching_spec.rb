require "rails_helper"

RSpec.describe "Organization switching", type: :request do
  let(:password) { "Password123!" }
  let(:user) { create(:user, password: password, password_confirmation: password) }
  let(:org_a) { create(:organization, name: "Org A") }
  let(:org_b) { create(:organization, name: "Org B") }
  let!(:membership_a) { create(:membership, :owner, user: user, organization: org_a) }
  let!(:membership_b) { create(:membership, :member, user: user, organization: org_b) }

  before { sign_in user }

  it "switches to another organization the user belongs to" do
    post switch_organization_path(org_b)

    expect(response).to redirect_to(dashboard_path)
    follow_redirect!
    expect(response.body).to include("Org B").or include("Switched organization")
  end

  it "does not switch to an organization the user does not belong to" do
    outsider_org = create(:organization, name: "Outsider")

    post switch_organization_path(outsider_org)

    expect(response).to have_http_status(:not_found)
  end

  it "scopes project access to the active organization" do
    project_a = create(:project, organization: org_a, created_by: user, name: "A project")
    project_b = create(:project, organization: org_b, created_by: user, name: "B project")

    # default active org is first active membership (org_a created/found first)
    get project_path(project_b)
    # should not be accessible when current org is A (policy scope/find should 404)
    expect(response).to have_http_status(:not_found)

    get project_path(project_a)
    expect(response).to have_http_status(:ok)
  end
end
