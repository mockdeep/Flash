# frozen_string_literal: true

# A learner's report that a word looks wrong, with their note, for review.
# From a card it points at the whole entry; from the Read tab at the sense
# one word in one sentence was given. It keeps a copy of the word as it was
# flagged, since the fix may change or delete it. Production-only user
# data, like stars.
class Flag < ApplicationRecord
  NOTE_LENGTH = 280

  belongs_to :user
  belongs_to :entry
  belongs_to :sense
  belongs_to :snippet_sentence

  validates :user, :term, :gloss, presence: true
  validates :note, presence: true, length: { maximum: NOTE_LENGTH }
  validates :language, inclusion: { in: WordList::LANGUAGES.keys }
  validates :entry, presence: true, on: :create
  validate(:one_open_flag, on: :create, if: :user)

  before_validation(:copy_entry, on: :create, if: :entry)

  normalizes :note, with: ->(note) { note.strip }

  scope :unresolved, -> { where(resolved_at: nil) }

  # Open flags first, each part newest first.
  def self.in_page_order
    order(arel_table[:resolved_at].desc.nulls_first, created_at: :desc)
  end

  # A card is one entry, from any of its senses, with every gloss the card
  # shows.
  def self.for_card(card, **)
    entry = Sense.find(card.sense_ids.first).entry
    new(entry:, gloss: card.back, **)
  end

  def self.for_token(sentence:, index:, **)
    sense = Sense.find(sentence.tokens.dig(index, "sense_id"))
    place = { snippet_sentence: sentence, token_index: index }
    new(entry: sense.entry, sense:, gloss: sense.gloss, **place, **)
  end

  # The user's open flag on the card's entry, if they have one.
  def self.open_for_card(user, card)
    entry_id = Sense.where(id: card.sense_ids).select(:entry_id)
    user.flags.unresolved.find_by(entry_id:, sense: nil)
  end

  def resolved? = resolved_at.present?

  private

  # The word as it was flagged, since a fix may change or delete it.
  def copy_entry
    self.language = entry.language
    self.term = entry.term
    self.reading = entry.reading
  end

  def one_open_flag
    taken =
      if sense
        user.flags.unresolved.exists?(snippet_sentence:, token_index:)
      else
        user.flags.unresolved.exists?(entry:, sense: nil)
      end
    errors.add(:base, "You've already flagged this word") if taken
  end
end
