require "rails_helper"

RSpec.describe "Memberships", type: :request do
  let(:organization) { create(:organization) }
  let(:owner) { create(:user) }
  let!(:owner_membership) { create(:membership, :owner, organization: organization, user: owner) }

  before do
    sign_in owner
    post switch_organization_path(organization)
  end

  it "prevents demoting the last owner (and self-role changes)" do
    patch organization_membership_path(organization, owner_membership), params: { membership: { role: "admin" } }

    expect(response).to redirect_to(root_path)
    expect(owner_membership.reload.role).to eq("owner")
  end

  it "prevents removing the last owner (and self-removal)" do
    delete organization_membership_path(organization, owner_membership)

    expect(response).to redirect_to(root_path)
    expect(owner_membership.reload).to be_present
  end

  it "does not allow an admin to promote a member to owner" do
    admin = create(:user)
    admin_membership = create(:membership, :admin, organization: organization, user: admin)
    member = create(:user)
    member_membership = create(:membership, :member, organization: organization, user: member)

    sign_in admin
    post switch_organization_path(organization)
    patch organization_membership_path(organization, member_membership), params: { membership: { role: "owner" } }

    expect(response).to redirect_to(organization_memberships_path(organization))
    expect(member_membership.reload.role).to eq("member")
    expect(admin_membership.reload.role).to eq("admin")
  end

  it "does not allow an admin to change an owner" do
    admin = create(:user)
    create(:membership, :admin, organization: organization, user: admin)
    owner2 = create(:user)
    owner2_membership = create(:membership, :owner, organization: organization, user: owner2)

    sign_in admin
    post switch_organization_path(organization)
    patch organization_membership_path(organization, owner2_membership), params: { membership: { role: "member" } }

    expect(response).to redirect_to(root_path)
    expect(owner2_membership.reload.role).to eq("owner")
  end
end
