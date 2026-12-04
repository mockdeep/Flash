# frozen_string_literal: true

# Learners' flags, reviewed locally: Fetch brings production's open flags
# down to a file per language, review writes each flag's resolution into
# it, and Resolve marks those resolved in production.
module Flags
  DIR = Rails.root.join("tmp/flags")
end
