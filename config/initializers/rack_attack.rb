# frozen_string_literal: true

# Basic rate limiting. Default store is in-memory (single-process).
# For multi-process/distributed deployments, configure a shared Rack::Attack.cache.store (e.g., Redis).
Rack::Attack.enabled = !Rails.env.test? || ENV["RACK_ATTACK_ENABLED"] == "1"

Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

# Throttle login attempts by IP
Rack::Attack.throttle("logins/ip", limit: 20, period: 60) do |req|
  if req.path == "/users/sign_in" && req.post?
    req.ip
  end
end

# Throttle login attempts by email (normalized)
Rack::Attack.throttle("logins/email", limit: 10, period: 60) do |req|
  if req.path == "/users/sign_in" && req.post?
    req.params.dig("user", "email").to_s.downcase.presence
  end
end

# Throttle password reset requests
Rack::Attack.throttle("password_resets/ip", limit: 10, period: 15.minutes) do |req|
  if req.path == "/users/password" && req.post?
    req.ip
  end
end

# Throttle API requests by IP (coarse)
Rack::Attack.throttle("api/ip", limit: 300, period: 5.minutes) do |req|
  req.ip if req.path.start_with?("/api/")
end

Rack::Attack.throttled_responder = lambda do |_request|
  [
    429,
    { "Content-Type" => "application/json", "Retry-After" => "60" },
    [ { error: "rate_limited" }.to_json ]
  ]
end
