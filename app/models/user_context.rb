class UserContext
  attr_reader :user, :organization, :membership

  def initialize(user, organization, membership)
    @user = user
    @organization = organization
    @membership = membership
  end

  def role
    membership&.role
  end

  def owner? = role == "owner"
  def admin? = role == "admin"
  def member? = role == "member"
  def viewer? = role == "viewer"
  def system_admin? = user&.system_admin?
  def active_member? = membership&.active?

  def can_write?
    %w[owner admin member].include?(role)
  end

  def can_manage?
    %w[owner admin].include?(role)
  end
end
