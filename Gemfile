source "https://rubygems.org"

ruby file: ".ruby-version"

gem "rails", "~> 8.1.4", ">= 8.1.4.1"
gem "propshaft"
gem "pg", "~> 1.1"
gem "puma", ">= 5.0"
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"
gem "tailwindcss-rails"
gem "jbuilder"

# Auth
gem "devise", ">= 5.0.4"
gem "bcrypt", "~> 3.1.7"
gem "rotp", "~> 6.3"
gem "rqrcode", "~> 2.2"

# Authorization
gem "pundit", "~> 2.4"

# Pagination & rate limiting
gem "pagy", "~> 43.8"
gem "rack-attack", "~> 6.7"

# Storage
gem "image_processing", ">= 2.0.3"
gem "aws-sdk-s3", "~> 1", require: false

# Jobs / cache / cable (DB-backed)
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"
gem "bootsnap", require: false

# Deployment
gem "kamal", require: false
gem "thruster", require: false

# Observability
gem "opentelemetry-sdk", "~> 1.8"
gem "opentelemetry-exporter-otlp", "~> 0.29"
gem "opentelemetry-instrumentation-all", "~> 0.74"
gem "prometheus-client", "~> 4.2"

# Billing SDK (used only by Stripe adapter; tests use fake adapter)
gem "stripe", "~> 13.0"

gem "tzinfo-data", platforms: %i[windows jruby]

group :development, :test do
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"
  gem "bundler-audit", require: false
  gem "brakeman", require: false
  gem "rubocop-rails-omakase", require: false
  gem "rspec-rails", "~> 7.1"
  gem "factory_bot_rails", "~> 6.4"
  gem "faker", "~> 3.5"
  # Pinned to verified Git tag (RubyGems package not available as of 2026-12-21).
  gem "tenantguard", git: "https://github.com/hendra/tenantguard.git", tag: "v0.1.0-rc.2"
end

group :development do
  gem "web-console"
  gem "letter_opener_web", "~> 3.0"
end

group :test do
  gem "capybara", "~> 3.40"
  gem "selenium-webdriver", "~> 4.27"
  gem "shoulda-matchers", "~> 6.4"
  gem "webmock", "~> 3.24"
  gem "simplecov", require: false
end
