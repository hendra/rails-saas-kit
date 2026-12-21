module Admin
  class UsersController < BaseController
    def index
      authorize [ :admin, :user ], :index?
      @users = User.order(created_at: :desc).limit(200)
    end

    def show
      @user = User.find(params[:id])
      authorize [ :admin, @user ], :show?
      @memberships = @user.memberships.includes(:organization)
    end
  end
end
