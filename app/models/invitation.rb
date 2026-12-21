class Invitation < ApplicationRecord
  belongs_to :organization
  belongs_to :invited_by, class_name: "User"

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, inclusion: { in: %w[admin member viewer] }
  validates :token_digest, presence: true, uniqueness: true
  validates :expires_at, presence: true

  scope :pending, -> { where(accepted_at: nil, revoked_at: nil).where("expires_at > ?", Time.current) }
  scope :expired, -> { where(accepted_at: nil, revoked_at: nil).where("expires_at <= ?", Time.current) }

  def pending?
    accepted_at.nil? && revoked_at.nil? && expires_at > Time.current
  end

  def expired?
    accepted_at.nil? && revoked_at.nil? && expires_at <= Time.current
  end

  def accepted? = accepted_at.present?
  def revoked? = revoked_at.present?

  def self.issue!(organization:, invited_by:, email:, role: "member", expires_in: 7.days)
    raw = SecureRandom.urlsafe_base64(32)
    invitation = create!(
      organization: organization,
      invited_by: invited_by,
      email: email.to_s.strip.downcase,
      role: role,
      token_digest: digest(raw),
      expires_at: Time.current + expires_in
    )
    [ invitation, raw ]
  end

  def self.find_by_token(raw)
    return nil if raw.blank?
    find_by(token_digest: digest(raw))
  end

  def self.digest(raw)
    Digest::SHA256.hexdigest(raw.to_s)
  end

  def accept!(user)
    raise ActiveRecord::RecordInvalid, self unless pending?
    raise ActiveRecord::RecordInvalid, self if organization.suspended?

    transaction do
      membership = organization.memberships.lock.find_or_initialize_by(user: user)
      if membership.persisted? && membership.active?
        # already a member
      else
        if organization.at_seat_limit? && !membership.persisted?
          errors.add(:base, "Seat limit reached for current plan")
          raise ActiveRecord::RecordInvalid, self
        end
        membership.role = role
        membership.status = "active"
        membership.invited_at = created_at
        membership.accepted_at = Time.current
        membership.save!
      end
      update!(accepted_at: Time.current)
      membership
    end
  end

  def revoke!
    update!(revoked_at: Time.current)
  end
end
