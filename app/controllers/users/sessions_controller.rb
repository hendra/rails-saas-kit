class Users::SessionsController < Devise::SessionsController
  def create
    self.resource = warden.authenticate!(auth_options)
    if resource.otp_required_for_sign_in?
      # Fully clear authenticated session before MFA challenge.
      warden.logout(resource_name)
      @current_user = nil
      session[:mfa_user_id] = resource.id
      session[:mfa_remember] = params.dig(:user, :remember_me) == "1"
      redirect_to users_mfa_path
    else
      set_flash_message!(:notice, :signed_in)
      sign_in(resource_name, resource)
      session.delete(:mfa_user_id)
      respond_with resource, location: after_sign_in_path_for(resource)
    end
  end
end
