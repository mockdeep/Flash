# frozen_string_literal: true

# A word a list shows under a card's front to say which of its twins the
# card is: a kanji as one of its readings is read in that word.
class AddExampleWordToSenseMemberships < ActiveRecord::Migration[8.1]
  def change
    add_column :sense_memberships, :example_word, :string
  end
end
