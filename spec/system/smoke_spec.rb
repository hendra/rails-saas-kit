require "rails_helper"

RSpec.describe "Smoke flow", type: :system do
  let(:password) { "Password123!" }
  let!(:user) { create(:user, password: password, password_confirmation: password) }

  it "signs in, creates an organization, and creates a project" do
    visit new_user_session_path
    fill_in "Email", with: user.email
    fill_in "Password", with: password
    click_button "Sign in"

    expect(page).to have_content("Create your organization")

    fill_in "Name", with: "Acme Co"
    click_button "Create organization"

    expect(page).to have_content("Organization created")
    expect(page).to have_content("Acme Co")

    click_link "Projects"
    click_link "New project"
    fill_in "Name", with: "Launch plan"
    fill_in "Description", with: "First project"
    click_button "Create Project"

    expect(page).to have_content("Project created")
    expect(page).to have_content("Launch plan")
  end
end
