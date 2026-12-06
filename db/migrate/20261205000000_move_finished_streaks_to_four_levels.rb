# frozen_string_literal: true

# Cards now finish at a streak of 4 rather than 3, so a card finished at 3
# moves up with it and stays finished. Music cards finish by rounds and are
# left alone.
class MoveFinishedStreaksToFourLevels < ActiveRecord::Migration[8.1]
  def up
    safety_assured do
      execute(<<~SQL.squish)
        UPDATE cards SET correct_streak = 4
        WHERE correct_streak = 3 AND type <> 'MusicCard'
      SQL
      execute(<<~SQL.squish)
        UPDATE skill_scores SET correct_streak = 4 WHERE correct_streak = 3
      SQL
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
