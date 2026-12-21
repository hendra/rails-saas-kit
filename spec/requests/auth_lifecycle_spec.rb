require "rails_helper"

RSpec.describe "Auth lifecycle", type: :request do
  let(:password) { "Password123!" }

  it "confirms a user with a valid confirmation token" do
    user = User.create!(email: "confirm-me@example.com", first_name: "Confirm", last_name: "Me", password: password, password_confirmation: password)
    expect(user.confirmed?).to eq(false)

    # Devise confirmable: generate token via token generator
    raw, enc = Devise.token_generator.generate(User, :confirmation_token)
    user.update_columns(confirmation_token: enc, confirmation_sent_at: Time.current)

    get user_confirmation_path(confirmation_token: raw)

    expect(user.reload.confirmed?).to eq(true)
  end

  it "does not confirm with invalid token" do
    user = User.create!(email: "bad-confirm@example.com", first_name: "Bad", last_name: "Confirm", password: password, password_confirmation: password)
    raw, enc = Devise.token_generator.generate(User, :confirmation_token)
    user.update_columns(confirmation_token: enc, confirmation_sent_at: Time.current)

    get user_confirmation_path(confirmation_token: "bogus")

    expect(user.reload.confirmed?).to eq(false)
  end

  it "locks account after configured failed attempts and unlocks with token" do
    user = create(:user, password: password, password_confirmation: password)
    max = User.maximum_attempts

    max.times do
      post user_session_path, params: { user: { email: user.email, password: "WrongPass123!" } }
    end

    user.reload
    expect(user.access_locked?).to eq(true)

    raw, enc = Devise.token_generator.generate(User, :unlock_token)
    user.update_columns(unlock_token: enc)
    get user_unlock_path(unlock_token: raw)
    expect(user.reload.access_locked?).to eq(false)
  end

  it "shows unlock resend page" do
    get new_user_unlock_path
    expect(response).to have_http_status(:ok)
  end
end
