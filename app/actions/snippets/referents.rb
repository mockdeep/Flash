# frozen_string_literal: true

module Snippets
  # Glosses a resolved chapter's third-person pronouns by whom they refer
  # to, in a language whose pronouns don't show it. Resolving gives each
  # pronoun the gloss of its job (subject, doer, owner) but often can't see
  # whom it means, which may be several sentences back, so this asks about
  # them all with the whole chapter in view and moves each to the gloss of
  # its job for a man, a woman, a thing or anyone at all, making that sense
  # if its word lacks it. A pronoun Sonnet can't settle goes to Opus with
  # the source's chapters before it; one still unsettled is left unresolved,
  # with whom it might be, for review.
  module Referents
    SETTLED = ["male", "female", "thing", "generic"].freeze
    GENDERS = [*SETTLED, "unclear"].freeze
    SCHEMA = {
      type: "object",
      additionalProperties: false,
      required: ["referents"],
      properties: {
        referents: {
          type: "array",
          items: {
            type: "object",
            additionalProperties: false,
            required: ["id", "referent", "gender"],
            properties: {
              id: { type: "integer" },
              referent: { type: "string" },
              gender: { type: "string", enum: GENDERS },
            },
          },
        },
      },
    }.freeze
    ASK = { list: "referents", schema: SCHEMA }.freeze

    # One pronoun token of the chapter, with the sense it was given.
    Pronoun = Data.define(:sentence, :index, :sense)

    # Returns the pronouns left unclear, or nil in a language whose pronouns
    # need nothing.
    def self.call(snippet)
      pronouns = snippet.source.language.pronouns or return
      found = found(snippet.sentences.to_a, pronouns)
      answers = answers(snippet, found, pronouns)

      by_sentence = found.each_with_index.group_by { |one, _| one.sentence }
      by_sentence.flat_map do |sentence, asked|
        refer(sentence, asked, answers, pronouns)
      end
    end

    def self.found(sentences, pronouns)
      ids = sentences.flat_map { it.tokens.filter_map { it["sense_id"] } }
      senses = Sense.where(id: ids).index_by(&:id)

      sentences.flat_map do |sentence|
        sentence.tokens.each_with_index.filter_map do |token, index|
          sense = senses[token["sense_id"]]
          next unless sense && pronouns.cover?(sense)

          Pronoun.new(sentence:, index:, sense:)
        end
      end
    end

    # Each pronoun's answer by its place in `found`: Sonnet's, or for one it
    # left unsettled, Opus's with the earlier chapters in view.
    def self.answers(snippet, found, pronouns)
      answers = ask(snippet, found, pronouns, model: Llm::SONNET)
      unsettled = found.each_index.reject { settled?(answers[it]) }
      return answers if unsettled.empty?

      retried = unsettled.map { found[it] }
      again = ask(snippet, retried, pronouns, model: Llm::OPUS, earlier: true)
      unsettled.each_with_index { |at, id| answers[at] = again[id] }
      answers
    end

    def self.ask(snippet, found, pronouns, model:, earlier: false)
      prompt = ReferentBriefing.call(snippet, found, earlier:)
      system = pronouns.prompt
      Llm::AskEach.call(found, prompt:, model:, system:, **ASK)
    end

    def self.settled?(answer) = SETTLED.include?(answer&.[]("gender"))

    # Saves a sentence's pronouns as answered; returns those left unclear.
    def self.refer(sentence, asked, answers, pronouns)
      tokens = sentence.tokens.map(&:dup)
      unclear =
        asked.filter_map do |pronoun, id|
          tokens[pronoun.index] = token(pronoun, answers[id], pronouns)
          pronoun unless settled?(answers[id])
        end
      sentence.update!(tokens:)
      unclear
    end

    def self.token(pronoun, answer, pronouns)
      token = pronoun.sentence.tokens[pronoun.index]
      return left(token, answer) unless settled?(answer)

      family = pronouns.family(pronoun.sense.gloss)
      sense = sibling(pronoun.sense, family[answer["gender"]])
      token.merge("sense_id" => sense.id)
    end

    def self.sibling(sense, gloss)
      return sense if sense.gloss == gloss

      sense.entry.senses.find_or_create_by!(gloss:)
    end

    def self.left(token, answer)
      candidates = answer&.[]("referent").presence || "no answer"
      note = "whom it refers to is unclear: #{candidates}"
      token.except("sense_id").merge("outcome" => "unresolved", "note" => note)
    end
  end
end
