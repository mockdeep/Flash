# frozen_string_literal: true

# A word's reading in its own script, a reading aid over the text where
# the entry's reading is romanized: Japanese kana for furigana.
class AddScriptReadingToEntries < ActiveRecord::Migration[8.1]
  def change
    add_column :entries, :script_reading, :string
  end
end
