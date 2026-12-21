class Current < ActiveSupport::CurrentAttributes
  attribute :user, :organization, :membership, :request_id, :ip_address
end
