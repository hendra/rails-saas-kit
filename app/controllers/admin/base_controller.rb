module Admin
  class BaseController < ApplicationController
    skip_before_action :require_organization!
    before_action :require_system_admin!

    private

    def require_system_admin!
      return if current_user&.system_admin?
      raise Pundit::NotAuthorizedError
    end

    def pundit_user
      UserContext.new(current_user, nil, nil)
    end
  end
end
