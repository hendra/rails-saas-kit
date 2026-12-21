class ApiKey < ApplicationRecord
  include TenantOwned

  belongs_to :created_by, class_name: "User"

  validates :name, presence: true, uniqueness: { scope: :organization_id }
  validates :token_prefix, :token_digest, presence: true
  validates :scopes, presence: true

  scope :active, -> { where(revoked_at: nil).where("expires_at IS NULL OR expires_at > ?", Time.current) }

  def self.issue!(organization:, created_by:, name:, scopes: "read", expires_at: nil)
    raw = "rsk_#{SecureRandom.urlsafe_base64(32)}"
    key = create!(
      organization: organization,
      created_by: created_by,
      name: name,
      token_prefix: raw[0, 12],
      token_digest: Digest::SHA256.hexdigest(raw),
      scopes: scopes,
      expires_at: expires_at
    )
    [ key, raw ]
  end

  def self.authenticate(raw)
    return nil if raw.blank?
    find_by(token_digest: Digest::SHA256.hexdigest(raw))
  end

  def active?
    revoked_at.nil? && (expires_at.nil? || expires_at > Time.current)
  end

  def revoked? = revoked_at.present?

  def revoke!
    update!(revoked_at: Time.current)
  end

  def scope_list
    scopes.to_s.split(",").map(&:strip).reject(&:blank?)
  end

  def allows?(scope)
    scope_list.include?("admin") || scope_list.include?(scope.to_s)
  end

  def touch_usage!
    update_column(:last_used_at, Time.current)
  end
end
