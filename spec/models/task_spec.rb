require "rails_helper"

RSpec.describe Task, type: :model do
  it "rejects a project from another organization" do
    org_a = create(:organization)
    org_b = create(:organization)
    project_b = create(:project, organization: org_b)
    task = build(:task, organization: org_a, project: project_b, title: "Bad")
    expect(task).not_to be_valid
    expect(task.errors[:project]).to be_present
  end

  it "rejects an assignee who is not an active member of the organization" do
    org = create(:organization)
    project = create(:project, organization: org)
    outsider = create(:user)
    task = build(:task, organization: org, project: project, title: "Bad assignee", assignee: outsider)

    expect(task).not_to be_valid
    expect(task.errors[:assignee]).to include("must be an active member of the organization")
  end

  it "allows an assignee who is an active member of the organization" do
    org = create(:organization)
    member = create(:user)
    create(:membership, organization: org, user: member, role: "member")
    project = create(:project, organization: org)
    task = build(:task, organization: org, project: project, title: "Ok", assignee: member)

    expect(task).to be_valid
  end
end
