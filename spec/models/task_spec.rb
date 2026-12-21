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
end
