require "rails_helper"

RSpec.describe "Invitations", type: :request do
  let(:password) { "Password123!" }
  let(:owner) { create(:user, password: password, password_confirmation: password) }
  let(:organization) { create(:organization) }
  let!(:owner_membership) { create(:membership, :owner, user: owner, organization: organization) }

  before do
    sign_in owner
  end

  it "creates an invitation for an authorized owner/admin" do
    expect {
      post organization_invitations_path(organization), params: { invitation: { email: "new.user@example.com", role: "member" } }
    }.to change(Invitation, :count).by(1)

    expect(response).to redirect_to(organization_invitations_path(organization))
    invitation = Invitation.order(:created_at).last
    expect(invitation.email).to eq("new.user@example.com")
    expect(invitation.role).to eq("member")
    expect(invitation.organization_id).to eq(organization.id)
    expect(invitation.pending?).to be(true)
  end

  it "ignores unsafe role values and defaults to member" do
    post organization_invitations_path(organization), params: { invitation: { email: "role-test@example.com", role: "owner" } }

    invitation = Invitation.order(:created_at).last
    expect(invitation.role).to eq("member")
  end

  it "revokes an invitation" do
    invitation, _raw = Invitation.issue!(organization: organization, invited_by: owner, email: "revoke@example.com", role: "member")

    delete organization_invitation_path(organization, invitation)

    expect(response).to redirect_to(organization_invitations_path(organization))
    expect(invitation.reload.revoked?).to be(true)
  end

  it "does not allow a member of another org to revoke an invitation" do
    other_org = create(:organization)
    other_owner = create(:user)
    create(:membership, :owner, user: other_owner, organization: other_org)
    invitation, _raw = Invitation.issue!(organization: other_org, invited_by: other_owner, email: "secret@example.com", role: "member")

    delete organization_invitation_path(other_org, invitation)

    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden).or redirect_to(root_path)
    expect(invitation.reload.revoked?).to be(false)
  end
end

RSpec.describe "Invitation acceptance", type: :request do
  let(:password) { "Password123!" }
  let(:owner) { create(:user, password: password, password_confirmation: password) }
  let(:organization) { create(:organization) }
  let!(:owner_membership) { create(:membership, :owner, user: owner, organization: organization) }
  let(:invitee) { create(:user, email: "invitee@example.com", password: password, password_confirmation: password) }

  it "accepts a valid pending invitation for the matching signed-in user" do
    invitation, raw = Invitation.issue!(organization: organization, invited_by: owner, email: invitee.email, role: "member")

    sign_in invitee
    post accept_invitation_path(token: raw)

    expect(response).to redirect_to(dashboard_path)
    expect(invitation.reload.accepted?).to be(true)
    membership = organization.memberships.find_by(user: invitee)
    expect(membership).to be_present
    expect(membership.role).to eq("member")
    expect(membership.active?).to be(true)
  end

  it "rejects an expired invitation token" do
    invitation, raw = Invitation.issue!(organization: organization, invited_by: owner, email: invitee.email, role: "member")
    invitation.update!(expires_at: 1.hour.ago)

    sign_in invitee
    get accept_invitation_path(token: raw)

    expect(response).to redirect_to(root_path)
    expect(invitation.reload.accepted?).to be(false)
  end

  it "rejects a revoked invitation token" do
    invitation, raw = Invitation.issue!(organization: organization, invited_by: owner, email: invitee.email, role: "member")
    invitation.revoke!

    sign_in invitee
    get accept_invitation_path(token: raw)

    expect(response).to redirect_to(root_path)
    expect(invitation.reload.accepted?).to be(false)
  end

  it "does not accept an invitation for a different signed-in email" do
    invitation, raw = Invitation.issue!(organization: organization, invited_by: owner, email: invitee.email, role: "member")
    other = create(:user, email: "other@example.com", password: password, password_confirmation: password)

    sign_in other
    post accept_invitation_path(token: raw)

    expect(response).to redirect_to(authenticated_root_path)
    expect(invitation.reload.accepted?).to be(false)
    expect(organization.memberships.find_by(user: other)).to be_nil
  end

  it "notifies org admins when an invitation is accepted" do
    invitation, raw = Invitation.issue!(organization: organization, invited_by: owner, email: invitee.email, role: "member")

    sign_in invitee
    expect {
      post accept_invitation_path(token: raw)
    }.to change { Notification.where(organization: organization, user: owner, kind: "invitation.accepted").count }.by(1)

    expect(response).to redirect_to(dashboard_path)
    note = Notification.find_by!(organization: organization, user: owner, kind: "invitation.accepted")
    expect(note.title).to include(invitee.email)
  end
end
