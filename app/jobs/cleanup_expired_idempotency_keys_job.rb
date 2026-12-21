# frozen_string_literal: true

class CleanupExpiredIdempotencyKeysJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomially_longer, attempts: 5

  # Idempotent: deleting already-deleted/old rows is a no-op.
  # Global maintenance job (no tenant context): removes expired idempotency records only.
  def perform(retention: 24.hours)
    cutoff = Time.current - retention
    IdempotencyKey.where("created_at < ?", cutoff).in_batches(of: 500).delete_all
  end
end
