# frozen_string_literal: true

module Api
  module V1
    class SnapshotsController < ApplicationController
      def create
        normalized = Snapshot.normalize_url!(params.require(:url))
        body = UrlContentFetcher.fetch!(normalized)
        digest = Digest::SHA256.hexdigest(body)

        snapshot = Snapshot.find_or_initialize_by(url: normalized)
        snapshot.content_sha256 = digest
        snapshot.save!

        status = snapshot.previously_new_record? ? :created : :ok
        render json: {
          url: snapshot.url,
          content_sha256: snapshot.content_sha256,
          added_at: snapshot.created_at.iso8601(3)
        }, status: status
      rescue UrlContentFetcher::Error => e
        render_fetch_error(e)
      end

      def read
        normalized = Snapshot.normalize_url!(params.require(:url))
        snapshot = Snapshot.find_by!(url: normalized)
        render json: {
          url: snapshot.url,
          content_sha256: snapshot.content_sha256,
          added_at: snapshot.created_at.iso8601(3)
        }
      end

      private

      def render_fetch_error(error)
        log_server_side_exception(error, context: "#{self.class.name}#fetch")
        payload = {
          error: "fetch_failed",
          message: fetch_error_public_message(error)
        }
        payload[:status] = error.status_code if error.is_a?(UrlContentFetcher::NonSuccessResponse)
        render json: payload, status: :unprocessable_entity
      end

      def fetch_error_public_message(error)
        case error
        when UrlContentFetcher::NonSuccessResponse
          "The URL could not be fetched."
        when UrlContentFetcher::TooLargeResponse
          "The response was too large."
        when UrlContentFetcher::TooManyRedirects
          "Too many redirects were followed."
        when UrlContentFetcher::RequestFailed
          "The URL could not be reached."
        when UrlContentFetcher::Error
          "Invalid URL."
        else
          "The URL could not be fetched."
        end
      end
    end
  end
end
