require "rails_helper"

RSpec.describe WebhookEndpoint, type: :model do
  let(:organization) { create(:organization) }

  it "is valid with an https URL" do
    endpoint = described_class.new(organization: organization, url: "https://example.test/webhooks", secret_digest: "digest", events: "*")
    expect(endpoint).to be_valid
  end

  it "rejects non-http(s) URLs" do
    endpoint = described_class.new(organization: organization, url: "javascript:alert(1)", secret_digest: "digest", events: "*")
    expect(endpoint).not_to be_valid
    expect(endpoint.errors[:url]).to be_present
  end

  it "requires organization (tenant ownership)" do
    endpoint = described_class.new(url: "https://example.test/webhooks", secret_digest: "digest", events: "*")
    expect(endpoint).not_to be_valid
  end
end
