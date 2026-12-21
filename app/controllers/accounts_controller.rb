class AccountsController < ApplicationController
  skip_before_action :require_organization!

  def show
    authorize :account, :show?
    @user = current_user
  end

  def update
    authorize :account, :update?
    @user = current_user
    email_changing = account_params[:email].present? && account_params[:email].to_s.downcase != @user.email.to_s.downcase
    if email_changing && !@user.valid_password?(params[:current_password].to_s)
      @user.errors.add(:current_password, "is required to change your email")
      return render :show, status: :unprocessable_content
    end

    if @user.update(account_params)
      AuditEvent.record!(action: "user.profile_updated", actor: current_user, metadata: { user_id: @user.id, email_change_requested: email_changing })
      notice = if email_changing
        "Account updated. Check your new email address to confirm the email change."
      else
        "Account updated."
      end
      redirect_to account_path, notice: notice
    else
      render :show, status: :unprocessable_content
    end
  end

  def enable_mfa
    authorize :account, :update?
    current_user.generate_otp_secret! unless current_user.otp_secret.present?
    redirect_to account_path, notice: "MFA secret generated. Scan the QR code and confirm."
  end

  def confirm_mfa
    authorize :account, :update?
    unless current_user.otp_secret.present?
      redirect_to account_path, alert: "Generate an MFA secret first." and return
    end
    if current_user.verify_otp(params[:otp_code])
      @recovery_codes = current_user.enable_mfa!
      AuditEvent.record!(action: "user.mfa.enabled", actor: current_user, metadata: { user_id: current_user.id })
      render :recovery_codes
    else
      redirect_to account_path, alert: "Invalid code. MFA not enabled."
    end
  end

  def disable_mfa
    authorize :account, :update?
    unless current_user.valid_password?(params[:current_password].to_s)
      redirect_to account_path, alert: "Current password is required to disable MFA." and return
    end
    current_user.disable_mfa!
    AuditEvent.record!(action: "user.mfa.disabled", actor: current_user, metadata: { user_id: current_user.id })
    redirect_to account_path, notice: "MFA disabled."
  end

  def regenerate_recovery_codes
    authorize :account, :update?
    unless current_user.otp_required_for_sign_in?
      redirect_to account_path, alert: "Enable MFA first." and return
    end
    unless current_user.valid_password?(params[:current_password].to_s)
      redirect_to account_path, alert: "Current password is required to regenerate recovery codes." and return
    end
    @recovery_codes = current_user.enable_mfa!
    AuditEvent.record!(action: "user.mfa.recovery_codes_regenerated", actor: current_user, metadata: { user_id: current_user.id })
    render :recovery_codes
  end

  def request_deletion
    authorize :account, :update?
    unless current_user.valid_password?(params[:current_password].to_s)
      redirect_to account_path, alert: "Current password is required to request account deletion." and return
    end
    current_user.update!(deletion_requested_at: Time.current)
    AuditEvent.record!(action: "user.deletion_requested", actor: current_user, metadata: { user_id: current_user.id })
    redirect_to account_path, notice: "Account deletion requested."
  end

  def revoke_sessions
    authorize :account, :update?
    unless current_user.valid_password?(params[:current_password].to_s)
      redirect_to account_path, alert: "Current password is required to revoke sessions." and return
    end
    current_user.revoke_sessions!
    bypass_sign_in(current_user)
    AuditEvent.record!(action: "user.sessions_revoked", actor: current_user, metadata: { user_id: current_user.id })
    redirect_to account_path, notice: "All other sessions have been revoked."
  end

  private

  def account_params
    params.require(:user).permit(:first_name, :last_name, :email)
  end
end
