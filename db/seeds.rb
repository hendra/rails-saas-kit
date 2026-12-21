# frozen_string_literal: true

if Rails.env.production?
  puts "Skipping seeds in production."
  exit 0
end

puts "Seeding demo data..."

owner = User.find_or_create_by!(email: "owner@example.com") do |u|
  u.first_name = "Olivia"
  u.last_name = "Owner"
  u.password = "Password123!"
  u.password_confirmation = "Password123!"
  u.confirmed_at = Time.current
end

admin = User.find_or_create_by!(email: "admin@example.com") do |u|
  u.first_name = "Alex"
  u.last_name = "Admin"
  u.password = "Password123!"
  u.password_confirmation = "Password123!"
  u.confirmed_at = Time.current
end

member = User.find_or_create_by!(email: "member@example.com") do |u|
  u.first_name = "Morgan"
  u.last_name = "Member"
  u.password = "Password123!"
  u.password_confirmation = "Password123!"
  u.confirmed_at = Time.current
end

org = Organization.find_or_create_by!(slug: "acme") do |o|
  o.name = "Acme"
  o.plan_key = "pro"
  o.subscription_status = "active"
end
PlanCatalog.apply!(org, org.plan_key)
org.create_subscription!(plan_key: org.plan_key, status: "active", provider: "fake") unless org.subscription

Membership.find_or_create_by!(user: owner, organization: org) do |m|
  m.role = "owner"
  m.status = "active"
  m.accepted_at = Time.current
end
Membership.find_or_create_by!(user: admin, organization: org) do |m|
  m.role = "admin"
  m.status = "active"
  m.accepted_at = Time.current
end
Membership.find_or_create_by!(user: member, organization: org) do |m|
  m.role = "member"
  m.status = "active"
  m.accepted_at = Time.current
end

project = org.projects.find_or_create_by!(name: "Website refresh") do |p|
  p.description = "Update the marketing site and onboarding flow."
  p.created_by = owner
  p.status = "active"
end

org.projects.find_or_create_by!(name: "Mobile launch") do |p|
  p.description = "Prepare the mobile launch checklist."
  p.created_by = owner
  p.status = "active"
end

project.tasks.find_or_create_by!(title: "Design hero section", organization: org) do |t|
  t.description = "Create a clean hero with clear CTA."
  t.status = "in_progress"
end
project.tasks.find_or_create_by!(title: "Write pricing copy", organization: org) do |t|
  t.description = "Draft pricing page copy."
  t.status = "todo"
end

puts "Seeded: owner@example.com / Password123! (owner), admin@example.com / Password123!, member@example.com / Password123!"
