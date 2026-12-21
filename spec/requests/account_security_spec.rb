require "rails_helper"

RSpec.describe "Account security", type: :request do
  let(:password) { "Password!12345" }
  let(:user) { create(:user, password: password, password_confirmation: password) }
  let(:organization) { create(:organization) }
  let!(:membership) { create(:membership, :owner, organization: organization, user: user) }

  describe "password reset" do
    it "issues reset token and updates password with valid token" do
      token = user.send_reset_password_instructions
      expect(token).to be_present

      put user_password_path, params: {
        user: {
          reset_password_token: token,
          password: "NewPassword!12345",
          password_confirmation: "NewPassword!12345"
        }
      }

      expect(response).to have_http_status(:redirect)
      expect(user.reload.valid_password?("NewPassword!12345")).to be(true)
    end

    it "does not accept an invalid reset token" do
      put user_password_path, params: {
        user: {
          reset_password_token: "invalid-token",
          password: "NewPassword!12345",
          password_confirmation: "NewPassword!12345"
        }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload.valid_password?(password)).to be(true)
    end
  end

  describe "MFA" do
    it "requires MFA challenge when OTP is enabled" do
      user.generate_otp_secret!
      user.enable_mfa!

      post user_session_path, params: { user: { email: user.email, password: password } }

      expect(response).to redirect_to(users_mfa_path)
      # Must not be signed in until MFA is completed.
      get dashboard_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it "signs in after valid MFA code" do
      user.generate_otp_secret!
      user.enable_mfa!
      post user_session_path, params: { user: { email: user.email, password: password } }
      expect(response).to redirect_to(users_mfa_path)

      code = ROTP::TOTP.new(user.reload.otp_secret).now
      post users_mfa_path, params: { otp_code: code }

      expect(response).to have_http_status(:redirect)
      expect(controller.current_user).to eq(user)
    end

    it "rejects invalid MFA code" do
      user.generate_otp_secret!
      user.enable_mfa!
      post user_session_path, params: { user: { email: user.email, password: password } }

      post users_mfa_path, params: { otp_code: "000000" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(controller.current_user).to be_nil
    end

    it "accepts a recovery code once" do
      user.generate_otp_secret!
      codes = user.enable_mfa!
      post user_session_path, params: { user: { email: user.email, password: password } }

      post users_mfa_recovery_path, params: { recovery_code: codes.first }
      expect(response).to have_http_status(:redirect)
      expect(controller.current_user).to eq(user)

      sign_out user
      post user_session_path, params: { user: { email: user.email, password: password } }
      post users_mfa_recovery_path, params: { recovery_code: codes.first }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "sensitive account actions" do
    before do
      sign_in user
      post switch_organization_path(organization)
    end

    it "requires current password to disable MFA" do
      user.generate_otp_secret!
      user.enable_mfa!

      post disable_mfa_account_path, params: { current_password: "wrong" }

      expect(response).to redirect_to(account_path)
      expect(user.reload.otp_required_for_sign_in).to be(true)
    end

    it "disables MFA with current password" do
      user.generate_otp_secret!
      user.enable_mfa!

      post disable_mfa_account_path, params: { current_password: password }

      expect(response).to redirect_to(account_path)
      expect(user.reload.otp_required_for_sign_in).to be(false)
    end

    it "requires current password to request deletion" do
      post request_deletion_account_path, params: { current_password: "wrong" }

      expect(response).to redirect_to(account_path)
      expect(user.reload.deletion_requested_at).to be_nil
    end

    it "revokes sessions with current password and keeps current session signed in" do
      old_salt = user.authenticatable_salt

      post revoke_sessions_account_path, params: { current_password: password }

      expect(response).to redirect_to(account_path)
      expect(user.reload.sessions_invalidated_at).to be_present
      expect(user.authenticatable_salt).not_to eq(old_salt)
      # current request remains authenticated
      get account_path
      expect(response).to have_http_status(:ok)
    end

    it "rejects session revocation without current password" do
      post revoke_sessions_account_path, params: { current_password: "wrong" }

      expect(response).to redirect_to(account_path)
      expect(user.reload.sessions_invalidated_at).to be_nil
    end
  end
end
