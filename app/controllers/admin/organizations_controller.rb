module Admin
  class OrganizationsController < BaseController
    def index
      authorize [ :admin, :organization ], :index?
      @organizations = Organization.order(created_at: :desc).limit(200)
    end

    def show
      @organization = Organization.find(params[:id])
      authorize [ :admin, @organization ], :show?
      @memberships = @organization.memberships.includes(:user).order(created_at: :asc)
    end

    def update
      @organization = Organization.find(params[:id])
      authorize [ :admin, @organization ], :update?
      @organization.update!(params.require(:organization).permit(:name, :status))
      AuditEvent.record!(action: "admin.organization.updated", actor: current_user, organization: @organization, resource: @organization, metadata: { status: @organization.status })
      redirect_to admin_organization_path(@organization), notice: "Organization updated."
    end

    def suspend
      @organization = Organization.find(params[:id])
      authorize [ :admin, @organization ], :suspend?
      @organization.update!(status: "suspended")
      AuditEvent.record!(action: "admin.organization.suspended", actor: current_user, organization: @organization, resource: @organization)
      redirect_to admin_organization_path(@organization), notice: "Organization suspended."
    end

    def reactivate
      @organization = Organization.find(params[:id])
      authorize [ :admin, @organization ], :reactivate?
      @organization.update!(status: "active")
      AuditEvent.record!(action: "admin.organization.reactivated", actor: current_user, organization: @organization, resource: @organization)
      redirect_to admin_organization_path(@organization), notice: "Organization reactivated."
    end
  end
end
