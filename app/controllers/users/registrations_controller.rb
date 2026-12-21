class Users::RegistrationsController < Devise::RegistrationsController
  protected

  def after_sign_up_path_for(resource)
    if session[:pending_invitation_token].present?
      accept_invitation_path(token: session[:pending_invitation_token])
    else
      super
    end
  end

  def after_inactive_sign_up_path_for(resource)
    new_user_session_path
  end
end
