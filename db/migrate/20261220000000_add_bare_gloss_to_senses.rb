# frozen_string_literal: true

# A noun's gloss shows with "the" before it, translating its article (la
# casa "the house"), except where English uses none (el lunes "Monday").
class AddBareGlossToSenses < ActiveRecord::Migration[8.1]
  def change
    add_column :senses, :bare_gloss, :boolean, default: false, null: false
  end
end
