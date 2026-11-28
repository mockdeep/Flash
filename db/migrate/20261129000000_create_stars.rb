# frozen_string_literal: true

# A word a learner wants to look into later, by its headword in a language,
# so it covers every reading of it and outlives compendium edits.
# Production-only user data, like reading_places.
class CreateStars < ActiveRecord::Migration[8.1]
  def change
    create_table :stars do |t|
      t.references(
        :user,
        null: false,
        foreign_key: { on_delete: :cascade },
        index: false,
      )
      t.string :language, null: false
      t.string :headword, null: false
      t.timestamps
      t.index [:user_id, :language, :headword], unique: true
    end
  end
end
