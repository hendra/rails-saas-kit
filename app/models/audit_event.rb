class AuditEvent < ApplicationRecord
  belongs_to :organization, optional: true
  belongs_to :actor, class_name: "User", optional: true

  validates :action, :occurred_at, presence: true

  scope :recent, -> { order(occurred_at: :desc) }

  before_update :prevent_mutation
  before_destroy :prevent_mutation

  def self.record!(action:, organization: Current.organization, actor: Current.user, resource: nil, metadata: {}, request_id: Current.request_id, ip_address: Current.ip_address)
    create!(
      action: action,
      organization: organization,
      actor: actor,
      resource_type: resource&.class&.name,
      resource_id: resource&.id,
      metadata: redact(metadata),
      request_id: request_id,
      ip_address: ip_address,
      occurred_at: Time.current
    )
  end

  def self.redact(hash)
    sensitive = %w[password password_confirmation token secret otp otp_code code recovery_code credit_card]
    hash.to_h.stringify_keys.each_with_object({}) do |(k, v), out|
      out[k] = if sensitive.any? { |s| k.to_s.downcase.include?(s) }
        "[REDACTED]"
      elsif v.is_a?(Hash)
        redact(v)
      else
        v
      end
    end
  end

  private

  def prevent_mutation
    errors.add(:base, "Audit events are append-only")
    throw :abort
  end
end
