# frozen_string_literal: true

# A learner's report that a word looks wrong, with their note, for review.
# Production-only user data, like stars: it keeps a copy of the word as it
# was, so a push that deletes the entry, sense or sentence only clears the
# link. A learner has one open flag on an entry from its card, and one on
# a word in a sentence from the Read tab.
class CreateFlags < ActiveRecord::Migration[8.1]
  def change
    create_table(:flags) do |t|
      links(t)
      t.string :language, null: false
      t.string :term, null: false
      t.string :reading
      t.string :gloss, null: false
      t.text :note, null: false
      t.datetime :resolved_at
      t.text :resolution
      t.timestamps
      t.index [:user_id, :created_at]
    end
    add_open_indexes
  end

  private

  def links(table)
    table.references(
      :user, null: false, foreign_key: { on_delete: :cascade }, index: false
    )
    table.references :entry, foreign_key: { on_delete: :nullify }
    table.references :sense, foreign_key: { on_delete: :nullify }
    table.references :snippet_sentence, foreign_key: { on_delete: :nullify }
    table.integer :token_index
  end

  def add_open_indexes
    add_index :flags,
              [:user_id, :entry_id],
              unique: true,
              where: "resolved_at IS NULL AND sense_id IS NULL",
              name: "index_flags_open_on_entry"
    add_index :flags,
              [:user_id, :snippet_sentence_id, :token_index],
              unique: true,
              where: "resolved_at IS NULL AND sense_id IS NOT NULL",
              name: "index_flags_open_on_token"
  end
end
