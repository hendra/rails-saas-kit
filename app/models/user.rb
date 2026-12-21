class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :confirmable, :lockable, :trackable

  has_many :memberships, dependent: :destroy
  has_many :organizations, through: :memberships
  has_many :created_projects, class_name: "Project", foreign_key: :created_by_id, inverse_of: :created_by, dependent: :nullify
  has_many :notifications, dependent: :destroy
  has_many :audit_events, foreign_key: :actor_id, inverse_of: :actor, dependent: :nullify

  validates :first_name, :last_name, presence: true, length: { maximum: 100 }
  validates :email, presence: true, uniqueness: { case_sensitive: false }

  scope :active, -> { where(deactivated_at: nil, deleted_at: nil) }

  def full_name
    [ first_name, last_name ].compact_blank.join(" ").presence || email
  end

  def active_for_authentication?
    super && deactivated_at.nil? && deleted_at.nil?
  end

  def inactive_message
    return :deleted if deleted_at.present?
    return :deactivated if deactivated_at.present?
    super
  end

  def system_admin?
    system_admin
  end

  def otp_provisioning_uri(issuer: "RailsSaaSKit")
    return nil unless otp_secret.present?
    totp = ROTP::TOTP.new(otp_secret, issuer: issuer)
    totp.provisioning_uri(email)
  end

  def verify_otp(code)
    return false if otp_secret.blank? || code.blank?
    totp = ROTP::TOTP.new(otp_secret)
    totp.verify(code.to_s, drift_behind: 30, drift_ahead: 30).present?
  end

  def generate_otp_secret!
    update!(otp_secret: ROTP::Base32.random_base32)
  end

  def enable_mfa!
    codes = Array.new(10) { SecureRandom.hex(5) }
    digests = codes.map { |c| Digest::SHA256.hexdigest(c) }
    update!(otp_required_for_sign_in: true, otp_enabled_at: Time.current, otp_backup_codes_digest: digests.join("\n"))
    codes
  end

  def disable_mfa!
    update!(otp_required_for_sign_in: false, otp_secret: nil, otp_backup_codes_digest: nil, otp_enabled_at: nil)
  end

  def use_backup_code!(code)
    return false if code.blank? || otp_backup_codes_digest.blank?
    digests = otp_backup_codes_digest.split("\n")
    digest = Digest::SHA256.hexdigest(code.to_s)
    idx = digests.index(digest)
    return false unless idx
    digests.delete_at(idx)
    update!(otp_backup_codes_digest: digests.join("\n"))
    true
  end

  def membership_for(organization)
    return nil unless organization
    memberships.find_by(organization_id: organization.id)
  end

  # Invalidate all existing sessions/remember-me tokens by changing the salt.
  def revoke_sessions!
    update!(sessions_invalidated_at: Time.current)
  end

  def authenticatable_salt
    "#{super}#{sessions_invalidated_at&.utc&.to_i}"
  end
end
