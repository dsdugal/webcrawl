# frozen_string_literal: true

FactoryBot.define do
  factory :snapshot do
    sequence(:url) { |n| "https://example.com/page#{n}" }
    content_sha256 { "a" * 64 }
  end
end
