# frozen_string_literal: true

require "capybara/rspec"

Capybara.server = :puma, { Silent: true }
Capybara.server_host = "127.0.0.1"
Capybara.default_max_wait_time = 5
Capybara.save_path = Rails.root.join("tmp/screenshots")

# Work around Capybara+Selenium CDP reset issue in some Chrome environments
# ("invalid argument: * is not a valid URL" during reset!/cookie clear).
module CapybaraChromeResetRescue
  def reset!
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError, Selenium::WebDriver::Error::WebDriverError
    begin
      @browser&.manage&.delete_all_cookies
    rescue StandardError
      nil
    end
    begin
      @browser&.execute_cdp("Network.clearBrowserCookies")
    rescue StandardError
      nil
    end
    begin
      @browser&.navigate&.to("about:blank")
    rescue StandardError
      nil
    end
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetRescue)

RSpec.configure do |config|
  config.before(:each, type: :system) do
    # Selenium drives the app in a separate thread/process context; transactional
    # fixtures are not visible there. Disable transactions for system specs and
    # clean tables manually.
    self.use_transactional_tests = false

    driver = ENV.fetch("SYSTEM_TEST_DRIVER", "headless_chrome").to_sym
    if driver == :rack_test
      driven_by :rack_test
    else
      driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ] do |options|
        options.add_argument("--headless=new")
        options.add_argument("--no-sandbox")
        options.add_argument("--disable-dev-shm-usage")
        options.add_argument("--disable-gpu")
        options.add_argument("--window-size=1400,1400")
      end
    end
  end

  config.append_after(:each, type: :system) do
    # Keep cleanup explicit and limited to app tables (no schema tables).
    conn = ApplicationRecord.connection
    tables = conn.tables - %w[schema_migrations ar_internal_metadata]
    next if tables.empty?
    quoted = tables.map { |t| conn.quote_table_name(t) }.join(", ")
    conn.execute("TRUNCATE TABLE #{quoted} RESTART IDENTITY CASCADE")
  rescue StandardError => e
    warn "system test cleanup failed: #{e.class}: #{e.message}"
  end
end
