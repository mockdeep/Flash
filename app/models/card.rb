# frozen_string_literal: true

class Card < ApplicationRecord
  include StudyCounters

  self.ignored_columns += ["status"]

  SEPARATOR = "; "

  # A multi-gloss back stores its display form: semicolon parts squished,
  # deduped, and rejoined with the separator.
  NORMALIZE_BACK =
    lambda do |back|
      back.split(";").map(&:squish).compact_blank.uniq.join(SEPARATOR)
    end

  belongs_to :deck
  belongs_to :source_card, class_name: "Card"
  has_many :card_distractors, dependent: :delete_all

  normalizes :back, with: NORMALIZE_BACK

  validates :deck_id, presence: true

  scope :done, ->(round) { where(correct_streak: round..) }
  scope :not_done, ->(round) { where(correct_streak: ...round) }
  scope :ordered, -> { order(:id) }
  scope :waiting,
        ->(on) { where(arel_table[:last_correct_at].gteq(due_before(on))) }
  scope :due,
        lambda { |on|
          where(last_correct_at: nil)
            .or(where(arel_table[:last_correct_at].lt(due_before(on))))
        }

  def self.due_before(on) = Deck.due_before(arel_table[:correct_streak], on:)

  # Each card's back with the reading of its front, and the front.
  def self.answer_options = pluck(:back, :reading, :front)

  def done? = correct_streak >= deck.finish_streak

  # A miss resets the streak; when the chosen answer is given it's also
  # remembered as a distractor for future option lists (the reading stage
  # passes none - a reading miss never records a translation distractor).
  def record_miss!(chosen_answer = nil)
    transaction do
      super()
      record_distractor(chosen_answer) if chosen_answer
    end
  end

  def distractors = card_distractors.map(&:text)

  # Preset and remembered decoys are bare text, with no front to read.
  def decoys = distractors.map { [it, nil, nil] }

  def homograph? = false

  # Only a language list sets one.
  def example_word = nil

  def to_row
    {
      front:,
      back:,
      category:,
      reading:,
      example_front:,
      example_back:,
      distractors:,
    }
  end

  private

  def record_distractor(text)
    card_distractors.find_or_create_by!(text:)
  end
end
