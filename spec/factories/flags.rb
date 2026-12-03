# frozen_string_literal: true

FactoryBot.define do
  factory(:flag) do
    user
    entry
    note { "This doesn't look right." }
    gloss { "a gloss" }
  end
end
