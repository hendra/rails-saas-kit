# frozen_string_literal: true

require "rails_helper"

RSpec.describe CleanupExpiredIdempotencyKeysJob, type: :job do
  let(:org) { create(:organization) }

  it "deletes expired idempotency keys and keeps recent ones (idempotent)" do
    expired = IdempotencyKey.create!(
      organization: org,
      key: "expired-1",
      request_path: "/api/v1/projects",
      request_method: "POST",
      request_hash: "hash-expired",
      response_status: 201,
      response_body: { data: { id: "x" } },
      created_at: 2.days.ago,
      updated_at: 2.days.ago
    )
    active = IdempotencyKey.create!(
      organization: org,
      key: "active-1",
      request_path: "/api/v1/projects",
      request_method: "POST",
      request_hash: "hash-active",
      response_status: 201,
      response_body: { data: { id: "y" } }
    )

    expect {
      described_class.perform_now
      described_class.perform_now # idempotent second run
    }.to change { IdempotencyKey.count }.by(-1)

    expect(IdempotencyKey.exists?(expired.id)).to be(false)
    expect(IdempotencyKey.exists?(active.id)).to be(true)
  end
end
