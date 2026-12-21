require "rails_helper"

RSpec.describe Project, type: :model do
  it "is valid with valid attributes" do
    project = build(:project)
    expect(project).to be_valid
  end

  it "requires a name" do
    project = build(:project, name: "")
    expect(project).not_to be_valid
  end

  it "enforces tenant-scoped uniqueness on name" do
    org = create(:organization)
    creator = create(:user)
    create(:project, organization: org, created_by: creator, name: "Same")
    dup = build(:project, organization: org, created_by: creator, name: "Same")
    expect(dup).not_to be_valid
  end
end
