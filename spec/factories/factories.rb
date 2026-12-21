FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    first_name { "Test" }
    last_name { "User" }
    password { "Password123!" }
    password_confirmation { "Password123!" }
    confirmed_at { Time.current }

    trait :system_admin do
      system_admin { true }
    end

    trait :unconfirmed do
      confirmed_at { nil }
    end

    trait :mfa_enabled do
      otp_secret { ROTP::Base32.random_base32 }
      otp_required_for_sign_in { true }
      otp_enabled_at { Time.current }
      otp_backup_codes_digest { [ Digest::SHA256.hexdigest("recovery-1") ].join("\n") }
    end
  end

  factory :organization do
    sequence(:name) { |n| "Org #{n}" }
    sequence(:slug) { |n| "org-#{n}" }
    plan_key { "free" }
    subscription_status { "inactive" }
    status { "active" }
  end

  factory :membership do
    association :user
    association :organization
    role { "owner" }
    status { "active" }
    accepted_at { Time.current }

    trait :owner do
      role { "owner" }
    end

    trait :admin do
      role { "admin" }
    end

    trait :member do
      role { "member" }
    end

    trait :viewer do
      role { "viewer" }
    end
  end

  factory :project do
    association :organization
    association :created_by, factory: :user
    sequence(:name) { |n| "Project #{n}" }
    description { "A test project" }
    status { "active" }
  end

  factory :task do
    association :organization
    sequence(:title) { |n| "Task #{n}" }
    status { "todo" }
    project { association(:project, organization: organization, created_by: create(:user)) }
  end

  factory :invitation do
    association :organization
    association :invited_by, factory: :user
    sequence(:email) { |n| "invite#{n}@example.com" }
    role { "member" }
    token_digest { Digest::SHA256.hexdigest(SecureRandom.urlsafe_base64(32)) }
    expires_at { 7.days.from_now }
  end

  factory :api_key do
    association :organization
    association :created_by, factory: :user
    sequence(:name) { |n| "Key #{n}" }
    token_prefix { "rsk_test1234" }
    token_digest { Digest::SHA256.hexdigest("rsk_test_#{SecureRandom.hex(16)}") }
    scopes { "read,write" }
  end

  factory :notification do
    association :organization
    association :user
    kind { "info" }
    title { "Hello" }
    body { "World" }
  end
end
