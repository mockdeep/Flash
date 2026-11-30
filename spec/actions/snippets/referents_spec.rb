# frozen_string_literal: true

require "rails_helper"

RSpec.describe Snippets::Referents do
  def source
    @source ||= create(:source, word_list: create(:word_list, language: "fil"))
  end

  def chapter = @chapter ||= create(:snippet, source:, body: "Umalis siya.")

  def pronoun(headword: "siya", gloss: "he")
    entry =
      Entry.find_by(language: "fil", headword:) ||
      create(:entry, language: "fil", headword:)
    create(:sense, entry:, gloss:)
  end

  # A sentence of the chapter whose second token is the pronoun.
  def said(sense = pronoun)
    tokens = [
      { "text" => "Umalis" },
      { "text" => sense.entry.headword, "sense_id" => sense.id },
      { "text" => "." },
    ]
    create(:snippet_sentence, snippet: chapter, body: "Umalis siya.", tokens:)
  end

  def referents(*genders)
    rows =
      genders.each_with_index.map do |gender, id|
        { id:, referent: "Don Juan or Don Pedro", gender: }
      end
    { referents: rows }
  end

  def refer(*answers)
    llm.answer(*answers.map { referents(*it) })
    described_class.call(chapter)
  end

  def gloss_of(sentence)
    Sense.find(sentence.reload.tokens.second["sense_id"]).gloss
  end

  def prompt(call = llm.calls.first) = JSON.parse(call.prompt)

  describe ".call" do
    it "asks nothing in a language whose pronouns need nothing" do
      create(:snippet_sentence, tokens: [{ "text" => "我" }])

      described_class.call(Snippet.last)

      expect(llm.calls).to be_empty
    end

    it "returns nothing in a language whose pronouns need nothing" do
      expect(described_class.call(create(:snippet))).to be_nil
    end

    it "asks nothing about a word that isn't a pronoun" do
      said(pronoun(headword: "rito", gloss: "it"))

      refer

      expect(llm.calls).to be_empty
    end

    it "asks nothing about a pronoun's word used for another job" do
      said(pronoun(headword: "ito", gloss: "this"))

      refer

      expect(llm.calls).to be_empty
    end

    it "asks Sonnet" do
      said

      refer(["male"])

      expect(llm.calls.sole.model).to eq("claude-sonnet-5-5")
    end

    it "asks under the language's prompt" do
      said

      refer(["male"])

      expect(llm.calls.sole.system).to eq(Language::FILIPINO.pronouns.prompt)
    end

    it "gives every sentence of the chapter" do
      create(:snippet_sentence, snippet: chapter, body: "Dumating si Juan.")
      said

      refer(["male"])

      expect(prompt["sentences"].pluck("text"))
        .to eq(["Dumating si Juan.", "Umalis siya."])
    end

    it "marks each pronoun with the gloss of its job" do
      said
      asked = { "sid" => 0, "marked" => "Umalis【siya】.", "gloss" => "he" }

      refer(["male"])

      expect(prompt["pronouns"].sole).to include(asked)
    end

    it "moves a pronoun to the gloss of its job for the answer" do
      sentence = said

      refer(["female"])

      expect(gloss_of(sentence)).to eq("she")
    end

    it "makes the sense its word lacks" do
      said

      expect { refer(["female"]) }.to change(Sense, :count).by(1)
    end

    it "moves a pronoun to a sense its word has" do
      said
      she = pronoun(gloss: "she")

      refer(["female"])

      expect(SnippetSentence.pointing_at(she)).to exist
    end

    it "keeps a sense that already fits" do
      sentence = said

      expect { refer(["male"]) }.not_to(change { sentence.reload.tokens })
    end

    it "glosses a pronoun said of no one in particular as singular they" do
      sentence = said(pronoun(headword: "niya", gloss: "by him"))

      refer(["generic"])

      expect(gloss_of(sentence)).to eq("by them (singular)")
    end

    it "asks Opus about a pronoun Sonnet left unclear" do
      said

      refer(["unclear"], ["male"])

      expect(llm.calls.second.model).to eq("claude-opus-5-5")
    end

    it "asks Opus only about the pronouns left unclear" do
      said
      said(pronoun(headword: "niya", gloss: "his"))

      refer(["male", "unclear"], ["male"])

      expect(prompt(llm.calls.second)["pronouns"].sole["word"]).to eq("niya")
    end

    it "gives Opus the chapters before this one" do
      create(:snippet, source:, heading: "I", body: "Si Juan ay prinsipe.")
      said
      before = [{ "heading" => "I", "text" => "Si Juan ay prinsipe." }]

      refer(["unclear"], ["male"])

      expect(prompt(llm.calls.second)["earlier"]).to eq(before)
    end

    it "gives Sonnet no earlier chapters" do
      create(:snippet, source:, body: "Si Juan ay prinsipe.")
      said

      refer(["male"])

      expect(prompt).not_to have_key("earlier")
    end

    it "uses Opus's answer" do
      sentence = said

      refer(["unclear"], ["female"])

      expect(gloss_of(sentence)).to eq("she")
    end

    it "leaves a pronoun still unclear unresolved" do
      sentence = said
      note = "whom it refers to is unclear: Don Juan or Don Pedro"
      left = { "text" => "siya", "outcome" => "unresolved", "note" => note }

      refer(["unclear"], ["unclear"])

      expect(sentence.reload.tokens.second).to eq(left)
    end

    it "leaves a pronoun without an answer unresolved" do
      sentence = said

      refer([], [])

      expect(sentence.reload.tokens.second["note"])
        .to eq("whom it refers to is unclear: no answer")
    end

    it "returns the pronouns left unclear" do
      said

      expect(refer(["unclear"], ["unclear"]).sole.index).to eq(1)
    end
  end
end
