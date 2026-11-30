# frozen_string_literal: true

module Snippets
  # A language's third-person pronouns, whose gloss depends on whom they
  # refer to: the `words` themselves, and for each job they do (subject,
  # doer, owner) the glosses it takes for a man, a woman, a thing or animal,
  # and anyone at all. `Referents` asks whom each refers to under `prompt`,
  # and moves the pronoun to the gloss of its job for the answer.
  Pronouns =
    Data.define(:words, :families, :prompt) do
      def family(gloss) = families.find { it.value?(gloss) }

      # Whether a token's sense is one of these pronouns doing a job.
      def cover?(sense)
        words.include?(sense.entry.headword) && family(sense.gloss).present?
      end
    end
end
