require "rails_helper"

RSpec.describe "Ownership transfer effects", type: :request do
  let(:password) { "Password123!" }
  let(:owner) { create(:user, password: password, password_confirmation: password) }
  let(:admin) { create(:user, password: password, password_confirmation: password) }
  let(:member) { create(:user, password: password, password_confirmation: password) }
  let(:org) { create(:organization) }

  before do
    create(:membership, :owner, user: owner, organization: org)
    create(:membership, :admin, user: admin, organization: org)
    create(:membership, :member, user: member, organization: org)
  end

  it "old owner loses owner-only ability after transfer (role downgrade takes effect)" do
    sign_in owner
    post switch_organization_path(org)
    target = org.memberships.find_by!(user_id: admin.id)
    post transfer_ownership_organization_path(org), params: { membership_id: target.id }
    expect(target.reload.role).to eq("owner")

    # old owner is now admin; attempting another owner-only transfer must be denied
    another_target = org.memberships.find_by!(user_id: member.id)
    post transfer_ownership_organization_path(org), params: { membership_id: another_target.id }

    expect(response).to redirect_to(root_path)
    expect(another_target.reload.role).to eq("member")
  end

  it "blocks invitation acceptance when organization is suspended" do
    invitation, raw = Invitation.issue!(organization: org, invited_by: owner, email: "suspended-invitee@example.com", role: "member")
    org.update!(status: "suspended")
    invitee = create(:user, email: "suspended-invitee@example.com", password: password, password_confirmation: password)

    sign_in invitee
    post accept_invitation_path(token: raw)

    expect(invitation.reload.accepted?).to be(false)
    expect(org.memberships.find_by(user: invitee)).to be_nil
  end
end
