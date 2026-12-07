# frozen_string_literal: true

module Snippets
  # Closes a reviewed snippet, with its source's front matter: every Chinese
  # word must have a sense. Puts a
  # traditional text's spellings on its senses (Spell), remembers the
  # spellings a review has passed (RecordSpellings) and the readings in a
  # language's own script (RecordScriptReadings), strips the
  # pipeline's working keys from its tokens, so the snippet reads
  # finished and can be pushed, adds its senses to its word_list, and files
  # the list's new memberships by category. Safe to run again: a finished
  # snippet only gets whatever filing a failed run left undone.
  module Finish
    CATEGORIZE_BATCH = 50

    class Unfinished < StandardError; end

    def self.call(snippet)
      unsensed!(snippet)
      snippet.transaction do
        Spell.call(snippet)
        RecordSpellings.call(snippet)
        RecordScriptReadings.call(snippet)
        snippet.sentences_with_front_matter.each { strip(it) }
        Attach.call(snippet)
        snippet.update!(status: "finished")
      end
      categorize(snippet)
    end

    def self.unsensed!(snippet)
      words =
        snippet.sentences_with_front_matter.flat_map do |sentence|
          sentence.tokens.filter_map do |token|
            next unless sentence.needs_sense?(token) && token["sense_id"].nil?

            token["text"]
          end
        end
      return if words.empty?

      raise(Unfinished, "Words without a sense: #{words.uniq.join(", ")}")
    end

    def self.strip(sentence)
      tokens =
        sentence.tokens.map do |token|
          token.slice(*SnippetSentence::TOKEN_KEYS)
        end
      sentence.update!(tokens:)
    end

    def self.categorize(snippet)
      batches = snippet.word_list.sense_memberships.uncategorized
        .in_batches(of: CATEGORIZE_BATCH)
      batches.each { |batch| Categorize.call(batch.to_a, snippet.language) }
    end
  end
end
