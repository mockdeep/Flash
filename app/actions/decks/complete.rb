# frozen_string_literal: true

module Decks
  # Finishes every card in a deck, leaving today's count and goal alone. A
  # card never viewed counts as viewed, so it reads as finished rather than
  # new, and a streak already past the last level stays. A language deck's
  # scores are the owner's on each sense, so its words read as finished in
  # every deck and on every Read tab that holds them.
  module Complete
    FLAT = <<~SQL.squish
      correct_streak = GREATEST(correct_streak, #{Deck::LEVELS}),
      view_count = GREATEST(view_count, 1),
      updated_at = CURRENT_TIMESTAMP
    SQL
    SCORE = <<~SQL.squish
      correct_streak = GREATEST(skill_scores.correct_streak, #{Deck::LEVELS}),
      view_count = GREATEST(skill_scores.view_count, 1),
      updated_at = excluded.updated_at
    SQL

    def self.call(deck)
      deck.flat_cards? ? deck.cards.update_all(FLAT) : score(deck)
    end

    def self.score(deck)
      rows = score_rows(deck)
      return if rows.empty?

      SkillScore.upsert_all(
        rows,
        unique_by: [:user_id, :sense_id, :skill],
        on_duplicate: Arel.sql(SCORE),
      )
    end

    def self.score_rows(deck)
      CardSenses.senses(deck.word_list_id).ids.map do |sense_id|
        {
          user_id: deck.user_id,
          sense_id:,
          skill: deck.skill,
          correct_streak: Deck::LEVELS,
          view_count: 1,
        }
      end
    end
  end
end
