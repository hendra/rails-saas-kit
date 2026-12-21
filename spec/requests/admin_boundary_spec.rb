require "rails_helper"

RSpec.describe "Admin boundary", type: :request do
  let(:password) { "Password123!" }

  it "denies a regular tenant user access to system admin pages" do
    user = create(:user, password: password, password_confirmation: password)
    org = create(:organization)
    create(:membership, :owner, user: user, organization: org)

    sign_in user
    get admin_root_path

    expect(response).to redirect_to(root_path)
  end

  it "denies an unauthenticated user access to system admin pages" do
    get admin_root_path
    expect(response).to redirect_to(new_user_session_path)
  end

  it "allows a system admin to access admin dashboard" do
    admin = create(:user, :system_admin, password: password, password_confirmation: password)
    sign_in admin

    get admin_root_path

    expect(response).to have_http_status(:ok)
  end

  it "does not allow a tenant user to suspend another organization via admin route" do
    user = create(:user, password: password, password_confirmation: password)
    org = create(:organization)
    create(:membership, :owner, user: user, organization: org)
    target = create(:organization, status: "active")

    sign_in user
    post suspend_admin_organization_path(target)

    expect(response).to redirect_to(root_path)
    expect(target.reload.status).to eq("active")
  end
end
