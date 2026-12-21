require "rails_helper"

RSpec.describe "Authentication", type: :request do
  let(:password) { "Password123!" }
  let(:user) { create(:user, password: password, password_confirmation: password) }

  it "signs in with valid credentials" do
    post user_session_path, params: { user: { email: user.email, password: password } }
    expect(response).to redirect_to(authenticated_root_path)
  end

  it "rejects invalid credentials" do
    post user_session_path, params: { user: { email: user.email, password: "wrong" } }
    expect(response).to have_http_status(:unprocessable_entity).or have_http_status(:ok)
    expect(response.body).to include("Invalid Email or password").or include("Invalid")
  end

  it "blocks access to dashboard when unauthenticated" do
    get dashboard_path
    expect(response).to redirect_to(new_user_session_path)
  end
end
