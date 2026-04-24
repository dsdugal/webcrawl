# frozen_string_literal: true

class Snapshot < ApplicationRecord
  SHA256_HEX = /\A[a-f0-9]{64}\z/i

  validates :url, presence: true, uniqueness: true
  validates :content_sha256, presence: true, format: { with: SHA256_HEX }

  before_validation :normalize_url_attribute

  def self.normalize_url!(raw)
    UrlNormalizer.normalize(raw)
  end

  private

  def normalize_url_attribute
    self.url = self.class.normalize_url!(url) if url.present?
  end
end
