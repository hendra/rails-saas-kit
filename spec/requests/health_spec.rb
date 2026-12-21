# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Health endpoints", type: :request do
  it "returns healthz ok" do
    get "/healthz"
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["status"]).to eq("ok")
    expect(body["time"]).to be_present
  end

  it "returns readyz with dependency checks" do
    get "/readyz"
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["status"]).to eq("ok")
    expect(body["checks"]["database"]).to eq("ok")
  end
end
