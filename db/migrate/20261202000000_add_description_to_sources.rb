# frozen_string_literal: true

# A few sentences about a source: what the work is, and how this copy
# differs from the printed one where it does.
class AddDescriptionToSources < ActiveRecord::Migration[8.1]
  def change
    add_column(:sources, :description, :text)
  end
end
