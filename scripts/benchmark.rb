# frozen_string_literal: true

require "json"
require "fileutils"
require "securerandom"

def percentile(values, p)
  sorted = values.sort
  return 0 if sorted.empty?
  rank = (p / 100.0) * (sorted.length - 1)
  lower = sorted[rank.floor]
  upper = sorted[rank.ceil]
  lower + (upper - lower) * (rank - rank.floor)
end

iterations = (ENV["BENCH_ITERATIONS"] || 50).to_i
warmup = (ENV["BENCH_WARMUP"] || 10).to_i

user = User.find_or_create_by!(email: "bench@example.com") do |u|
  u.first_name = "Bench"
  u.last_name = "Mark"
  u.password = "Password123!"
  u.password_confirmation = "Password123!"
  u.confirmed_at = Time.current
end

org = Organization.find_or_create_by!(slug: "bench-org") do |o|
  o.name = "Benchmark Org"
  o.plan_key = "pro"
  o.subscription_status = "active"
end
PlanCatalog.apply!(org, org.plan_key)
Membership.find_or_create_by!(user: user, organization: org) do |m|
  m.role = "owner"
  m.status = "active"
  m.accepted_at = Time.current
end

# Seed dataset
existing = org.projects.count
needed = [ 200 - existing, 0 ].max
needed.times do |i|
  org.projects.create!(name: "Bench Project #{existing + i + 1}", description: "Benchmark project", created_by: user, status: "active")
end

# Warmup
warmup.times do
  org.projects.order(created_at: :desc).limit(20).to_a
end

# Scoped query benchmark
query_times = []
iterations.times do
  t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  org.projects.order(created_at: :desc).limit(20).to_a
  t1 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  query_times << ((t1 - t0) * 1000)
end

# CRUD benchmark (create/update/delete)
crud_times = []
iterations.times do |i|
  t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  p = org.projects.create!(name: "Bench CRUD #{SecureRandom.hex(6)}", description: "x", created_by: user, status: "active")
  p.update!(description: "updated")
  p.destroy!
  t1 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  crud_times << ((t1 - t0) * 1000)
end

# API-style list payload benchmark
api_times = []
iterations.times do
  t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  projects = org.projects.order(created_at: :desc).limit(20)
  projects.map { |p| { id: p.id, name: p.name, status: p.status } }
  t1 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  api_times << ((t1 - t0) * 1000)
end

results = {
  timestamp_utc: Time.now.utc.iso8601,
  environment: {
    ruby: RUBY_VERSION,
    rails: Rails.version,
    db_adapter: ActiveRecord::Base.connection.adapter_name,
    db_version: ActiveRecord::Base.connection.select_value("SHOW server_version"),
    host: `hostname`.strip,
    platform: RUBY_PLATFORM
  },
  dataset: { organization_projects: org.projects.count, iterations: iterations, warmup: warmup },
  benchmarks: {
    scoped_projects_list_ms: { p50: percentile(query_times, 50).round(3), p95: percentile(query_times, 95).round(3), p99: percentile(query_times, 99).round(3), min: query_times.min.round(3), max: query_times.max.round(3) },
    project_crud_ms: { p50: percentile(crud_times, 50).round(3), p95: percentile(crud_times, 95).round(3), p99: percentile(crud_times, 99).round(3), min: crud_times.min.round(3), max: crud_times.max.round(3) },
    api_style_list_payload_ms: { p50: percentile(api_times, 50).round(3), p95: percentile(api_times, 95).round(3), p99: percentile(api_times, 99).round(3), min: api_times.min.round(3), max: api_times.max.round(3) }
  },
  notes: [
    "Single-process local benchmark against a disposable development/test PostgreSQL container.",
    "Not a production capacity claim."
  ]
}

FileUtils.mkdir_p("tmp/verify")
File.write("tmp/verify/benchmark.json", JSON.pretty_generate(results))
puts JSON.pretty_generate(results)
