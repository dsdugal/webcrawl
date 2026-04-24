# frozen_string_literal: true

require "net/http"

class UrlContentFetcher
  MAX_RESPONSE_BYTES = 10.megabytes
  MAX_REDIRECTS = 5
  OPEN_TIMEOUT = 10
  READ_TIMEOUT = 15
  USER_AGENT = "WebCrawl/1.0 (+https://github.com/)"

  class Error < StandardError; end
  class NonSuccessResponse < Error
    attr_reader :status_code

    def initialize(status_code)
      @status_code = status_code
      super("HTTP #{status_code}")
    end
  end

  class TooLargeResponse < Error; end
  class TooManyRedirects < Error; end
  class RequestFailed < Error; end

  class << self
    def fetch!(url_string)
      uri = URI.parse(url_string)
      validate_uri!(uri)

      redirects = 0
      loop do
        raise TooManyRedirects, "too many redirects" if redirects > MAX_REDIRECTS

        body, status, location = perform_request(uri)
        return body if status == 200

        if redirect?(status) && location.present?
          uri = URI.join(uri.to_s, location)
          validate_uri!(uri)
          redirects += 1
          next
        end

        raise NonSuccessResponse.new(status)
      end
    end

    private

    def validate_uri!(uri)
      raise Error, "only HTTP and HTTPS URLs are allowed" unless uri.is_a?(URI::HTTP)
      raise Error, "URL must include a host" if uri.host.blank?
    end

    def redirect?(status)
      [ 301, 302, 303, 307, 308 ].include?(status)
    end

    def perform_request(uri)
      Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: OPEN_TIMEOUT,
        read_timeout: READ_TIMEOUT
      ) do |http|
        req = Net::HTTP::Get.new(uri)
        req["User-Agent"] = USER_AGENT

        http.request(req) do |res|
          status = res.code.to_i
          if status == 200
            body = read_body_limited(res)
            return [ body, status, nil ]
          end

          if redirect?(status)
            return [ nil, status, res["location"] ]
          end

          return [ nil, status, nil ]
        end
      end
    rescue SocketError, IOError, Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNREFUSED, Errno::ETIMEDOUT => e
      raise RequestFailed, e.message
    end

    def read_body_limited(response)
      body = +""
      response.read_body do |chunk|
        body << chunk
        raise TooLargeResponse, "response body exceeds #{MAX_RESPONSE_BYTES} bytes" if body.bytesize > MAX_RESPONSE_BYTES
      end
      body
    end
  end
end
