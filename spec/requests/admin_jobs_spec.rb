require "rails_helper"

RSpec.describe "Admin jobs", type: :request do
  let(:password) { "Password123!" }
  let(:system_admin) { create(:user, password:, system_admin: true) }
  let(:regular_user) { create(:user, password:) }

  it "denies non-system-admin users" do
    sign_in regular_user, scope: :user
    get admin_jobs_path
    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to match(/not authorized/i)
  end

  it "allows system admin to view jobs page" do
    sign_in system_admin, scope: :user
    get admin_jobs_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Jobs")
  end
end
