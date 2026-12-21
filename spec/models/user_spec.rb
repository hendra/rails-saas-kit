require "rails_helper"

RSpec.describe User, type: :model do
  it "validates presence of names" do
    user = build(:user, first_name: "", last_name: "")
    expect(user).not_to be_valid
  end

  it "generates and verifies OTP" do
    user = create(:user)
    user.generate_otp_secret!
    code = ROTP::TOTP.new(user.otp_secret).now
    expect(user.verify_otp(code)).to be(true)
  end

  it "uses recovery code only once" do
    user = create(:user)
    user.generate_otp_secret!
    codes = user.enable_mfa!
    expect(user.use_backup_code!(codes.first)).to be(true)
    expect(user.use_backup_code!(codes.first)).to be(false)
  end
end
