# frozen_string_literal: true

class ApplicationController < ActionController::API
  include SafeApiErrors

  rescue_from ActiveRecord::RecordNotFound, with: :not_found
  rescue_from ArgumentError, with: :bad_request
  rescue_from ActionController::ParameterMissing, with: :parameter_missing

  private

  def parameter_missing(exception)
    log_server_side_exception(exception, context: "#{self.class.name}#parameter_missing")
    render json: { error: "bad_request", message: "Missing required parameter." },
      status: :bad_request
  end

  def not_found(exception)
    log_server_side_exception(exception, context: "#{self.class.name}#not_found")
    render json: { error: "not_found", message: "Resource not found." }, status: :not_found
  end

  def bad_request(exception)
    log_server_side_exception(exception, context: "#{self.class.name}#bad_request")
    render json: { error: "bad_request", message: "Invalid request." }, status: :bad_request
  end
end
