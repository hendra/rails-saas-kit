require "rails_helper"

RSpec.describe "Ownership transfer", type: :request do
  let(:password) { "Password123!" }
  let(:owner) { create(:user) }
  let(:admin) { create(:user) }
  let(:member) { create(:user) }
  let(:org) { create(:organization) }

  before do
    create(:membership, :owner, user: owner, organization: org)
    create(:membership, :admin, user: admin, organization: org)
    create(:membership, :member, user: member, organization: org)
  end

  it "allows owner to transfer ownership to an active member" do
    sign_in owner
    post switch_organization_path(org)
    target = org.memberships.find_by!(user_id: admin.id)

    post transfer_ownership_organization_path(org), params: { membership_id: target.id }

    expect(response).to redirect_to(organization_memberships_path(org))
    expect(target.reload.role).to eq("owner")
    expect(org.memberships.find_by!(user_id: owner.id).role).to eq("admin")
    expect(AuditEvent.where(action: "organization.ownership_transferred", organization_id: org.id).count).to eq(1)
  end

  it "blocks non-owner from transferring ownership" do
    sign_in admin
    post switch_organization_path(org)
    target = org.memberships.find_by!(user_id: member.id)

    post transfer_ownership_organization_path(org), params: { membership_id: target.id }

    expect(response).to redirect_to(root_path)
    expect(target.reload.role).to eq("member")
  end

  it "rejects transfer to self" do
    sign_in owner
    post switch_organization_path(org)
    self_membership = org.memberships.find_by!(user_id: owner.id)

    post transfer_ownership_organization_path(org), params: { membership_id: self_membership.id }

    expect(response).to redirect_to(organization_memberships_path(org))
    expect(self_membership.reload.role).to eq("owner")
  end
end
