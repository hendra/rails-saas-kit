class PlanCatalog
  Plan = Struct.new(:key, :name, :seat_limit, :project_limit, :storage_limit_bytes, :api_request_limit, :entitlements, keyword_init: true)

  DEFAULTS = {
    "free" => {
      key: "free", name: "Free", seat_limit: 3, project_limit: 5,
      storage_limit_bytes: 100 * 1024 * 1024, api_request_limit: 10_000,
      entitlements: { "api_access" => true, "exports" => false, "webhooks" => false, "advanced_roles" => false, "priority_support" => false }
    },
    "pro" => {
      key: "pro", name: "Pro", seat_limit: 20, project_limit: 100,
      storage_limit_bytes: 5 * 1024 * 1024 * 1024, api_request_limit: 100_000,
      entitlements: { "api_access" => true, "exports" => true, "webhooks" => true, "advanced_roles" => true, "priority_support" => false }
    },
    "business" => {
      key: "business", name: "Business", seat_limit: 100, project_limit: 1000,
      storage_limit_bytes: 50 * 1024 * 1024 * 1024, api_request_limit: 1_000_000,
      entitlements: { "api_access" => true, "exports" => true, "webhooks" => true, "advanced_roles" => true, "priority_support" => true }
    }
  }.freeze

  def self.all
    DEFAULTS.values.map { |attrs| Plan.new(**attrs) }
  end

  def self.fetch(key)
    attrs = DEFAULTS[key.to_s] || DEFAULTS["free"]
    Plan.new(**attrs)
  end

  def self.apply!(organization, plan_key)
    plan = fetch(plan_key)
    organization.update!(
      plan_key: plan.key,
      seat_limit: plan.seat_limit,
      project_limit: plan.project_limit,
      storage_limit_bytes: plan.storage_limit_bytes,
      api_request_limit: plan.api_request_limit
    )
  end
end
