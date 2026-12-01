# frozen_string_literal: true

# The unique (deck_id, front) index is partial, so counting a deck's cards
# (the decks page's progress) scanned the whole table for every deck.
class AddDeckIdIndexToCards < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index(:cards, :deck_id, algorithm: :concurrently)
  end
end
