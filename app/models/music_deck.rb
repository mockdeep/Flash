# frozen_string_literal: true

class MusicDeck < Deck
  after_initialize(:default_distractor_pool)

  # A correct answer finishes a whole window of cards but counts as one
  # completion, so a target's or all due cards' goal would overshoot.
  validates :goal_mode, exclusion: { in: ["target", "due"] }

  def self.model_name
    Deck.model_name
  end

  def music? = true

  # A round studies windows of that many cards, so a card is done once its
  # streak reaches the round.
  def finish_streak = round

  def completable? = false

  def card_type = "MusicCard"

  def flat_cards? = true

  def type_label = "Practice"

  private

  def default_distractor_pool
    self.distractor_pool ||= "none"
  end
end
