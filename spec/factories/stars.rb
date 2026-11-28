# frozen_string_literal: true

FactoryBot.define do
  factory(:star) do
    user
    language { "zh" }
    sequence(:headword) { |n| "字#{n}" }
  end
end
