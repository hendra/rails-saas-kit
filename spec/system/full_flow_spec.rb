require "rails_helper"
require "net/http"
require "uri"

RSpec.describe "Full SaaS browser flow", type: :system do
  around do |example|
    original_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :inline
    example.run
  ensure
    ActiveJob::Base.queue_adapter = original_adapter
  end

  def screenshot(name)
    path = Rails.root.join("docs/screenshots/#{name}.png")
    # Default: save to tmp for debugging without dirtying tracked docs screenshots.
    # Set CAPTURE_SCREENSHOTS=1 to refresh committed docs/screenshots artifacts.
    target = ENV["CAPTURE_SCREENSHOTS"] == "1" ? path : Rails.root.join("tmp/screenshots/#{name}.png")
    FileUtils.mkdir_p(File.dirname(target))
    page.save_screenshot(target)
  end

  def expect_with_cdp_retry(attempts: 3)
    tries = 0
    begin
      yield
    rescue Selenium::WebDriver::Error::UnknownError, Selenium::WebDriver::Error::StaleElementReferenceError
      tries += 1
      raise if tries >= attempts
      sleep 0.25
      retry
    end
  end

  def extract_confirmation_url(mail)
    body = mail.text_part&.decoded || mail.body.decoded
    normalize_mail_url(body[%r{https?://[^\s"]+/users/confirmation\?confirmation_token=[^\s"]+}])
  end

  def normalize_mail_url(url)
    return nil if url.blank?
    uri = URI.parse(url)
    server = Capybara.current_session.server
    uri.scheme = "http"
    uri.host = server.host
    uri.port = server.port
    uri.to_s
  end

  def perform_browser_sign_in(email:, password:)
    visit new_user_session_path
    expect(page).to have_field("Email")
    fill_in "Email", with: email
    fill_in "Password", with: password
    click_button "Sign in"
    expect(page).to have_no_current_path(new_user_session_path, wait: 10)
  end

  def browser_sign_out
    expect(page).to have_button("Sign out")
    click_button "Sign out"
    expect(page).to have_no_button("Sign out", wait: 10)
    expect(page).to have_content("Signed out").or have_content("Sign in")
  end

  def switch_to_org(name)
    visit organizations_path
    expect(page).to have_content("Organizations")
    expect(page).to have_content(name)
    within(find(".rounded-xl", text: name, match: :prefer_exact)) do
      click_button "Switch"
    end
    expect(page).to have_content("Switched organization").or have_content(name)
  end

  it "covers signup/verify, MFA, org/invite/role denial, CRUD/quota, billing/webhook, notifications, files, API keys, admin denial, logout" do
    ActionMailer::Base.deliveries.clear
    suffix = SecureRandom.hex(4)
    owner_email = "owner+#{suffix}@example.com"
    member_email = "member+#{suffix}@example.com"
    password = "Password123!"

    # --- Signup + email verification ---
    visit new_user_registration_path
    fill_in "First name", with: "Owner"
    fill_in "Last name", with: "User"
    fill_in "Email", with: owner_email
    fill_in "Password", with: password
    fill_in "Password confirmation", with: password
    click_button "Create account"

    expect(page).to have_content("A message with a confirmation link")
    confirmation_mail = ActionMailer::Base.deliveries.reverse.find { |m| Array(m.to).include?(owner_email) }
    expect(confirmation_mail).to be_present
    confirmation_url = extract_confirmation_url(confirmation_mail)
    expect(confirmation_url).to be_present
    visit confirmation_url
    expect(page).to have_content("Your email address has been successfully confirmed")

    # --- Sign in (no MFA yet) + create organization ---
    perform_browser_sign_in(email: owner_email, password: password)
    expect(page).to have_content("Create your organization")
    screenshot("01-onboarding")

    fill_in "Name", with: "Acme Co"
    click_button "Create organization"
    expect(page).to have_content("Organization created")
    expect(page).to have_content("Acme Co")
    screenshot("02-dashboard")

    # --- MFA setup + sign out + MFA login ---
    click_link "Account"
    click_button "Set up MFA"
    expect(page).to have_content("MFA secret generated")

    expect(page).to have_content("Scan this secret")
    otp = ROTP::TOTP.new(User.find_by!(email: owner_email).reload.otp_secret).now
    fill_in "otp_code", with: otp
    click_button "Confirm MFA"
    expect_with_cdp_retry { expect(page).to have_content("Recovery codes") }
    screenshot("03-mfa-recovery-codes")
    click_link "Back to account"
    expect(page).to have_content("MFA is enabled")

    browser_sign_out

    perform_browser_sign_in(email: owner_email, password: password)
    expect(page).to have_content("Two-factor verification")
    fill_in "otp_code", with: ROTP::TOTP.new(User.find_by!(email: owner_email).reload.otp_secret).now
    click_button "Verify"
    expect(page).to have_content("Acme Co").or have_content("Dashboard")

    # --- Invite member (second user) ---
    visit organization_invitations_path(Organization.find_by!(name: "Acme Co"))
    fill_in "Email", with: member_email
    select "Member", from: "Role"
    click_button "Send invitation"
    expect(page).to have_content("Invitation sent")
    screenshot("04-invitations")

    invite_mail = ActionMailer::Base.deliveries.reverse.find { |m| Array(m.to).include?(member_email) && m.subject.to_s.downcase.include?("invited") }
    expect(invite_mail).to be_present
    invite_body = invite_mail.text_part&.decoded || invite_mail.body.decoded
    invite_url = normalize_mail_url(invite_body[%r{https?://[^\s"]+/invitations/[^\s"]+/accept}])
    expect(invite_url).to be_present

    # Sign up invited member and accept invite
    browser_sign_out
    member = create(:user, email: member_email, password: password, password_confirmation: password)
    perform_browser_sign_in(email: member_email, password: password)
    expect(page).to have_no_content("Invalid Email or password")
    visit invite_url
    expect(page).to have_button("Accept invitation")
    click_button "Accept invitation"
    expect(page).to have_content("Invitation accepted")
    expect(page).to have_content("Acme Co")

    # --- Two organizations and role denial ---
    click_link "Orgs"
    click_link "New organization"
    fill_in "Name", with: "Beta Co"
    click_button "Create organization"
    expect(page).to have_content("Organization created")
    expect(page).to have_content("Beta Co")

    click_link "Orgs"
    expect(page).to have_content("Acme Co")
    expect(page).to have_content("Beta Co")
    screenshot("05-organizations")

    # Switch back to Acme and confirm member-role denial for billing
    switch_to_org("Acme Co")
    visit organization_billing_path(Organization.find_by!(name: "Acme Co"))
    expect(page).to have_content("not authorized").or have_content("You are not authorized")
    screenshot("06-role-denial")

    # --- Owner flow: project CRUD, file upload/download, quota, billing, API keys ---
    browser_sign_out
    perform_browser_sign_in(email: owner_email, password: password)
    # owner has MFA
    fill_in "otp_code", with: ROTP::TOTP.new(User.find_by!(email: owner_email).reload.otp_secret).now
    click_button "Verify"
    expect(page).to have_content("Acme Co").or have_content("Dashboard")

    click_link "Projects"
    expect(page).to have_content("New project")
    click_link "New project"
    expect(page).to have_field("Name")
    fill_in "Name", with: "Launch plan"
    fill_in "Description", with: "First project"
    attach_file "Attachments", Rails.root.join("spec/fixtures/files/sample.txt"), make_visible: true
    click_button "Create Project"
    expect(page).to have_content("Project created")
    expect(page).to have_content("Launch plan")
    expect(page).to have_content("sample.txt")
    screenshot("07-project")

    # File download (authorized) - verify link exists and fetch via HTTP with session cookies
    download_link = find_link("sample.txt")[:href]
    server = Capybara.current_session.server
    dl_uri = URI.parse(download_link)
    unless dl_uri.host
      dl_uri = URI("http://#{server.host}:#{server.port}#{download_link}")
    end
    cookies = page.driver.browser.manage.all_cookies.map { |c| "#{c[:name]}=#{c[:value]}" }.join("; ")
    dl_req = Net::HTTP::Get.new(dl_uri)
    dl_req["Cookie"] = cookies
    dl_res = Net::HTTP.start(dl_uri.hostname, dl_uri.port) { |http| http.request(dl_req) }
    expect(dl_res.code).to eq("200")
    expect(dl_res.body).to include("hello from rails saas kit")

    # Edit project
    visit projects_path
    click_link "Launch plan"
    expect(page).to have_content("Launch plan")
    click_link "Edit"
    expect(page).to have_field("Name")
    fill_in "Name", with: "Launch plan v2"
    click_button "Update Project"
    expect(page).to have_content("Project updated")
    expect(page).to have_content("Launch plan v2")

    # Quota limit (free plan project_limit = 5)
    existing = Organization.find_by!(name: "Acme Co").projects.count
    (existing + 1).upto(5) do |n|
      visit new_project_path
      expect(page).to have_field("Name")
      fill_in "Name", with: "Project #{n}"
      click_button "Create Project"
      expect(page).to have_content("Project created")
    end
    visit new_project_path
    expect(page).to have_field("Name")
    fill_in "Name", with: "Project over limit"
    click_button "Create Project"
    expect(page).to have_content("Project limit reached").or have_content("error")
    screenshot("08-quota-limit")

    # Billing upgrade (fake adapter) + webhook
    org = Organization.find_by!(name: "Acme Co")
    visit organization_billing_path(org)
    expect(page).to have_content("Billing")
    click_button "Checkout", match: :first
    expect(page).to have_content("Subscription activated").or have_content("Plan updated")
    expect(page).to have_content("Pro").or have_content("Active")
    screenshot("09-billing")

    # Real webhook call to the running server (signed)
    payload = {
      "id" => "evt_system_test_#{SecureRandom.hex(4)}",
      "type" => "subscription.active",
      "data" => { "organization_id" => org.id, "plan_key" => "business", "status" => "active" }
    }.to_json
    signature = OpenSSL::HMAC.hexdigest("SHA256", Rails.configuration.x.billing_webhook_secret.to_s, payload)
    server = Capybara.current_session.server
    uri = URI("http://#{server.host}:#{server.port}/webhooks/billing/fake")
    req = Net::HTTP::Post.new(uri)
    req["Content-Type"] = "application/json"
    req["X-Billing-Signature"] = signature
    req.body = payload
    res = Net::HTTP.start(uri.hostname, uri.port) { |http| http.request(req) }
    expect(res.code).to eq("200")
    visit organization_billing_path(org)
    expect(page).to have_content("Business")

    # API key create + revoke (rotation)
    visit organization_api_keys_path(org)
    fill_in "Name", with: "CI key"
    click_button "Create key"
    expect(page).to have_content("API key created")
    expect(page).to have_content("rsk_")
    screenshot("10-api-key")

    # create second key and revoke first (rotation)
    fill_in "Name", with: "CI key rotated"
    click_button "Create key"
    expect(page).to have_content("API key created")
    click_button("Revoke", match: :first)
    expect(page).to have_content("revoked").or have_content("API key revoked")

    # Notifications
    visit notifications_path
    expect(page).to have_content("Notifications").or have_content("No notifications")
    screenshot("11-notifications")

    # Admin denial for non-admin
    visit admin_root_path
    expect(page).to have_content("not authorized").or have_content("You are not authorized")

    # Cross-tenant file authorization check (owner in Acme cannot access Beta project file by URL)
    browser_sign_out
    perform_browser_sign_in(email: member_email, password: password)
    expect(page).to have_no_content("Invalid Email or password")
    switch_to_org("Beta Co")
    visit new_project_path
    fill_in "Name", with: "Beta secret"
    click_button "Create Project"
    expect(page).to have_content("Project created")
    beta_project = Project.unscoped.find_by!(name: "Beta secret")
    beta_project.files.attach(io: StringIO.new("hello from rails saas kit"), filename: "sample.txt", content_type: "text/plain")
    beta_attachment = beta_project.files.attachments.first
    beta_file_url = project_file_path(beta_project, beta_attachment)

    # Sign in as owner (Acme only) and attempt direct URL
    browser_sign_out
    perform_browser_sign_in(email: owner_email, password: password)
    fill_in "otp_code", with: ROTP::TOTP.new(User.find_by!(email: owner_email).reload.otp_secret).now
    click_button "Verify"
    expect(page).to have_content("Acme Co").or have_content("Dashboard")
    visit beta_file_url
    expect(page).to have_no_content("hello from rails saas kit")
    expect(page).to have_content("couldn't find").or have_content("not found").or have_content("Not Found").or have_content("The page you were looking for").or have_content("RecordNotFound")

    # Logout
    visit dashboard_path
    browser_sign_out
    expect(page).to have_content("Signed out").or have_content("Sign in")
  end
end
