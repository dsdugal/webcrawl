# frozen_string_literal: true

# Logs full exception details server-side; JSON responses use fixed phrases only
# (see ApplicationController rescuers and Api::V1::SnapshotsController#render_fetch_error).
module SafeApiErrors
  extend ActiveSupport::Concern

  private

  def log_server_side_exception(exception, context: nil)
    parts = [ context, "#{exception.class}: #{exception.message}" ].compact
    Rails.logger.warn(parts.join(" — "))
  end
end
