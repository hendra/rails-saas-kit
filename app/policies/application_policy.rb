class ApplicationPolicy
  attr_reader :ctx, :record

  def initialize(ctx, record)
    @ctx = ctx
    @record = record
  end

  def user = ctx.user
  def organization = ctx.organization
  def membership = ctx.membership

  def index? = false
  def show? = false
  def create? = false
  def new? = create?
  def update? = false
  def edit? = update?
  def destroy? = false

  def same_org?
    return false unless organization

    if record.is_a?(Organization)
      record.id == organization.id
    elsif record.respond_to?(:organization_id)
      record.organization_id == organization.id
    else
      false
    end
  end

  def active_member?
    ctx.active_member? && ctx.organization.present?
  end

  def manage?
    active_member? && ctx.can_manage?
  end

  def write?
    active_member? && ctx.can_write?
  end

  class Scope
    def initialize(ctx, scope)
      @ctx = ctx
      @scope = scope
    end

    def resolve
      raise NotImplementedError
    end

    private

    attr_reader :ctx, :scope
  end
end
