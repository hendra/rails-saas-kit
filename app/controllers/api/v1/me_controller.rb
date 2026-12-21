module Api
  module V1
    class MeController < BaseController
      def show
        require_scope!("read")
        render json: {
          data: {
            id: Current.user.id,
            email: Current.user.email,
            organization: { id: current_organization.id, name: current_organization.name, slug: current_organization.slug },
            role: Current.membership&.role
          }
        }
      end
    end
  end
end
