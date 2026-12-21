# frozen_string_literal: true

# One meaning of an entry, and the unit a learner studies: distractors key
# to it, and progress will. Word_lists select senses through memberships.
# A Mandarin sense also carries its traditional form, so one meaning written
# two ways in traditional is two senses.
class Sense < ApplicationRecord
  # A noun's gloss shows with "the" for its article (la casa "the house"),
  # unless the sense is marked as one English says bare (el lunes
  # "Monday"). The SQL builds a card's back; keep the two in step.
  SHOWN_GLOSS = <<~SQL.squish
    CASE WHEN entries.article IS NULL OR senses.bare_gloss THEN senses.gloss
    ELSE 'the ' || senses.gloss END
  SQL

  belongs_to :entry
  has_many :sense_memberships, dependent: :destroy
  has_many :word_lists, through: :sense_memberships
  has_many :sense_examples, dependent: :destroy
  has_many :sense_distractors, dependent: :delete_all
  has_many :skill_scores, dependent: :delete_all

  validates :gloss,
            presence: true,
            uniqueness: { scope: [:entry_id, :traditional] }

  # Senses a list holds or a snippet's token points at.
  def self.used
    listed = where(id: SenseMembership.select(:sense_id))

    listed.or(where(id: SnippetSentence.select(Snippet::TOKEN_SENSE_IDS)))
  end

  def shown_gloss
    entry.article.nil? || bare_gloss? ? gloss : "the #{gloss}"
  end
end
