# frozen_string_literal: true

# One word in one language: a headword plus its reading and, for a noun in
# a language whose lexicon has articles, its article, so two readings of
# the same written form (hai2 / huan2 for the same character) or two
# genders of one noun (o capital / a capital) are two entries. Where the
# reading is romanized, `script_reading` may hold it in the language's own
# script (Japanese kana), a reading aid over the text. The
# compendium's canonical record; word_lists select over it through its
# senses' memberships.
class Entry < ApplicationRecord
  has_many :senses, dependent: :restrict_with_exception
  has_many :spellings, dependent: :destroy

  validates :language, presence: true, inclusion: { in: WordList::LANGUAGES.keys }
  validates :headword, presence: true
  validates :headword, uniqueness: { scope: [:language, :reading, :article] }
  validates :article,
            inclusion: { in: ->(entry) { entry.lexicon.articles } },
            allow_nil: true

  normalizes :reading,
             :article,
             :script_reading,
             with: ->(value) { value.presence }

  # Longest unreviewed first, never-reviewed before all. Among ties, entries
  # a list or snippet uses go ahead, so the first pass reaches studied words
  # sooner.
  def self.in_review_order
    used = arel_table[:id].in(Sense.used.select(:entry_id).arel)

    order(
      arel_table[:reviewed_at].asc.nulls_first,
      Arel::Nodes::Grouping.new(used).desc,
      :id,
    )
  end

  def lexicon = Lexicon.for(language)

  # The headword as studied: a noun with its article, "a casa", or with
  # one cut short, "l'acqua".
  def term(written = headword)
    return written unless article
    return "#{article}#{written}" if article.end_with?("'")

    "#{article} #{written}"
  end
end
