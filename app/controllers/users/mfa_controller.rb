class Users::MfaController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :require_organization!
  skip_after_action :verify_authorized

  before_action :require_mfa_user!

  def show
  end

  def verify
    user = mfa_user
    if user.verify_otp(params[:otp_code])
      complete_sign_in(user)
    else
      flash.now[:alert] = "Invalid authentication code."
      render :show, status: :unprocessable_content
    end
  end

  def recovery
    user = mfa_user
    if user.use_backup_code!(params[:recovery_code])
      AuditEvent.record!(action: "user.mfa.recovery_code_used", actor: user, metadata: { user_id: user.id })
      complete_sign_in(user)
    else
      flash.now[:alert] = "Invalid recovery code."
      render :show, status: :unprocessable_content
    end
  end

  private

  def mfa_user
    @mfa_user ||= User.find_by(id: session[:mfa_user_id])
  end

  def require_mfa_user!
    return if mfa_user
    redirect_to new_user_session_path, alert: "Sign in first."
  end

  def complete_sign_in(user)
    session.delete(:mfa_user_id)
    remember = session.delete(:mfa_remember)
    sign_in(:user, user)
    user.remember_me! if remember
    AuditEvent.record!(action: "user.mfa.verified", actor: user, metadata: { user_id: user.id })
    redirect_to after_sign_in_path_for(user), notice: "Signed in successfully."
  end
end
