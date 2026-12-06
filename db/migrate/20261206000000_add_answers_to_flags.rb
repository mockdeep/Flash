# frozen_string_literal: true

# What a card showed when it was flagged: its options, the right one, the
# one picked, and at the typed levels what was typed. Read-tab flags have
# none.
class AddAnswersToFlags < ActiveRecord::Migration[8.1]
  def change
    add_column :flags, :answers, :jsonb
  end
end
