# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Snapshots", type: :request do
  describe "GET /api/v1/snapshots/read" do
    let(:url) { "https://Example.COM/path#frag" }
    let!(:snapshot) do
      create(:snapshot, url: "https://example.com/path", content_sha256: "b" * 64)
    end

    it "returns the snapshot when the URL matches after normalization" do
      get "/api/v1/snapshots/read", params: { url: url }

      expect(response).to have_http_status(:ok)
      body = response.parsed_body
      expect(body["url"]).to eq("https://example.com/path")
      expect(body["content_sha256"]).to eq("b" * 64)
      expect(body["added_at"]).to eq(snapshot.created_at.iso8601(3))
    end

    it "returns 404 when the URL is unknown" do
      get "/api/v1/snapshots/read", params: { url: "https://missing.example/" }

      expect(response).to have_http_status(:not_found)
      body = response.parsed_body
      expect(body["error"]).to eq("not_found")
      expect(body["message"]).to eq("Resource not found.")
      expect(body["message"]).not_to include("Snapshot")
      expect(body.to_json).not_to include("missing.example")
    end

    it "returns 400 when url param is missing" do
      get "/api/v1/snapshots/read"

      expect(response).to have_http_status(:bad_request)
      body = response.parsed_body
      expect(body["error"]).to eq("bad_request")
      expect(body["message"]).to eq("Missing required parameter.")
      expect(body["message"]).not_to include("url")
    end

    it "returns 400 for an invalid URL" do
      get "/api/v1/snapshots/read", params: { url: "not-a-url" }

      expect(response).to have_http_status(:bad_request)
      body = response.parsed_body
      expect(body["message"]).to eq("Invalid request.")
      expect(body.to_json).not_to include("not-a-url")
    end
  end

  describe "POST /api/v1/snapshots" do
    let(:target_url) { "https://example.com/fetch-me" }
    let(:response_body) { "<html>hello</html>" }
    let(:expected_digest) { Digest::SHA256.hexdigest(response_body) }

    before do
      stub_request(:get, target_url)
        .to_return(status: 200, body: response_body, headers: { "Content-Type" => "text/html" })
    end

    it "fetches the URL on 200, hashes the body, and creates a snapshot" do
      expect do
        post "/api/v1/snapshots", params: { url: target_url }
      end.to change(Snapshot, :count).by(1)

      expect(response).to have_http_status(:created)
      body = response.parsed_body
      expect(body["url"]).to eq("https://example.com/fetch-me")
      expect(body["content_sha256"]).to eq(expected_digest)
      expect(body["added_at"]).to be_present
    end

    it "updates an existing snapshot when the URL already exists" do
      create(:snapshot, url: "https://example.com/fetch-me", content_sha256: "c" * 64)

      expect do
        post "/api/v1/snapshots", params: { url: target_url }
      end.not_to change(Snapshot, :count)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["content_sha256"]).to eq(expected_digest)
    end

    it "returns 422 when the upstream response is not 200" do
      stub_request(:get, "https://example.com/not-found")
        .to_return(status: 404, body: "missing")

      post "/api/v1/snapshots", params: { url: "https://example.com/not-found" }

      expect(response).to have_http_status(422)
      body = response.parsed_body
      expect(body["error"]).to eq("fetch_failed")
      expect(body["message"]).to eq("The URL could not be fetched.")
      expect(body["message"]).not_to include("HTTP")
      expect(body["status"]).to eq(404)
      expect(Snapshot.count).to eq(0)
    end

    it "does not expose low-level socket error text on fetch failure" do
      leak = "LEAKY_SOCKET_DETAIL_XYZ789"
      stub_request(:get, "https://example.com/socket-fail")
        .to_raise(SocketError.new("getaddrinfo: #{leak}"))

      post "/api/v1/snapshots", params: { url: "https://example.com/socket-fail" }

      expect(response).to have_http_status(422)
      body = response.parsed_body
      expect(body["error"]).to eq("fetch_failed")
      expect(body["message"]).to eq("The URL could not be reached.")
      expect(response.body).not_to include(leak)
    end

    it "returns a generic message for disallowed URL schemes" do
      post "/api/v1/snapshots", params: { url: "ftp://example.com/file" }

      expect(response).to have_http_status(422)
      body = response.parsed_body
      expect(body["error"]).to eq("fetch_failed")
      expect(body["message"]).to eq("Invalid URL.")
      expect(response.body).not_to include("HTTP and HTTPS")
    end

    it "follows redirects and stores the hash of the final 200 body" do
      WebMock.reset!
      stub_request(:get, "https://a.example/start")
        .to_return(status: 302, headers: { "Location" => "https://b.example/final" })
      stub_request(:get, "https://b.example/final")
        .to_return(status: 200, body: "final")

      post "/api/v1/snapshots", params: { url: "https://a.example/start" }

      expect(response).to have_http_status(:created)
      expect(response.parsed_body["content_sha256"]).to eq(Digest::SHA256.hexdigest("final"))
    end
  end
end
