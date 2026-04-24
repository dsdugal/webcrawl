# frozen_string_literal: true

module UrlNormalizer
  module_function

  def normalize(url)
    raise ArgumentError, "URL must be present" if url.blank?

    uri = URI.parse(url.to_s.strip)
    raise ArgumentError, "URL must include a host" if uri.host.blank?

    uri.scheme = uri.scheme&.downcase
    uri.host = uri.host.downcase
    uri.fragment = nil
    uri.path = "/" if uri.path.blank?
    uri.to_s
  rescue URI::InvalidURIError
    raise ArgumentError, "Invalid URL"
  end
end
