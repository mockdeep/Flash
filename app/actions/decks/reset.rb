# frozen_string_literal: true

module Decks
  # Sends every card in a deck back to new, as if never studied, and a
  # music deck back to its first round. Remembered wrong answers stay. A
  # language deck's scores are the owner's on each sense, so its words go
  # back to new in every deck and on every Read tab that holds them.
  module Reset
    FLAT = {
      correct_count: 0,
      correct_streak: 0,
      view_count: 0,
      last_correct_at: nil,
    }.freeze

    def self.call(deck)
      Deck.transaction do
        deck.flat_cards? ? deck.cards.update_all(FLAT) : unscore(deck)
        deck.update!(round: 1) if deck.music?
      end
    end

    def self.unscore(deck)
      SkillScore.where(
        user_id: deck.user_id,
        skill: deck.skill,
        sense_id: CardSenses.senses(deck.word_list_id).select(:id),
      ).delete_all
    end
  end
end
