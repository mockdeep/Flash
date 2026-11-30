# frozen_string_literal: true

module Snippets
  # The prompt for asking whom a chapter's pronouns refer to: its sentences
  # in order, each pronoun marked among its neighbours with the gloss of
  # its job, and given `earlier`, the source's chapters before it.
  module ReferentBriefing
    # The chapters before this one given with `earlier`, nearest last.
    EARLIER = 3

    def self.call(snippet, pronouns, earlier: false)
      sentences = snippet.sentences.to_a
      sids = sentences.each_with_index.to_h

      {
        earlier: (before(snippet) if earlier),
        sentences: sentences.map.with_index { |one, sid| sentence(one, sid) },
        pronouns: pronouns.map.with_index { |one, id| asked(one, id, sids) },
      }.compact
    end

    def self.sentence(sentence, sid) = { sid:, text: sentence.body }

    def self.asked(pronoun, id, sids)
      sentence = pronoun.sentence
      occurrence = Occurrence.new(sentence:, index: pronoun.index)
      occurrence.to_prompt(id, sid: sids[sentence], wid: nil)
        .merge(gloss: pronoun.sense.gloss)
    end

    def self.before(snippet)
      chapters = snippet.source.snippets.take_while { it != snippet }
      chapters.last(EARLIER).map do |chapter|
        { heading: chapter.heading, text: chapter.body }.compact
      end
    end
  end
end
