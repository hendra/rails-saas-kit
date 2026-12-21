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

  it "rejects attachments that would exceed org storage limit" do
    org = create(:organization, storage_limit_bytes: 10)
    creator = create(:user)
    project = build(:project, organization: org, created_by: creator)
    project.files.attach(io: StringIO.new("hello world"), filename: "big.txt", content_type: "text/plain")

    expect(project).not_to be_valid
    expect(project.errors[:files].join).to match(/storage limit/)
  end

  it "allows attachments within org storage limit" do
    org = create(:organization, storage_limit_bytes: 1024)
    creator = create(:user)
    project = build(:project, organization: org, created_by: creator)
    project.files.attach(io: StringIO.new("hello"), filename: "ok.txt", content_type: "text/plain")

    expect(project).to be_valid
  end

  it "rejects attachments that would exceed org storage limit cumulatively across projects" do
    org = create(:organization, storage_limit_bytes: 10)
    creator = create(:user)
    existing = create(:project, organization: org, created_by: creator, name: "Existing")
    existing.files.attach(io: StringIO.new("123456"), filename: "a.txt", content_type: "text/plain")
    existing.save!

    project = build(:project, organization: org, created_by: creator, name: "New")
    project.files.attach(io: StringIO.new("123456"), filename: "b.txt", content_type: "text/plain")

    expect(project).not_to be_valid
    expect(project.errors[:files].join).to match(/storage limit/)
  end
end
