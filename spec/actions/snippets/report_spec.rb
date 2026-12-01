# frozen_string_literal: true

require "rails_helper"

RSpec.describe Snippets::Report do
  def love(gloss: "to love")
    create(:sense, entry: create(:entry, headword: "爱", reading: "ài"), gloss:)
  end

  def report(*tokens, title: "Love")
    source = create(:source, title:)
    snippet = create(:snippet, source:, status: "review")
    create(:snippet_sentence, snippet:, body: "我爱你。", tokens:)
    described_class.call(snippet)
  end

  def snippet_of(*sentence_tokens)
    snippet = create(:snippet)
    sentence_tokens.each_with_index do |tokens, position|
      create(:snippet_sentence, snippet:, position:, tokens:)
    end
    snippet
  end

  def curriculum_word(headword)
    list = create(:word_list, curriculum: true)
    sense = create(:sense, entry: create(:entry, headword:))
    create(:sense_membership, sense:, word_list: list)
  end

  def resolved(sense, outcome = "matched")
    { "text" => "爱", "outcome" => outcome, "sense_id" => sense.id }
  end

  def front_matter_report(*tokens)
    snippet = create(:snippet)
    create(:front_matter, source: snippet.source, body: "爱", tokens:)
    described_class.call(snippet)
  end

  describe ".call" do
    it "shows its source's unfinished front matter by its role" do
      expect(front_matter_report(resolved(love)))
        .to match(/^Sentence \d+ \(title\): 爱$/)
    end

    it "leaves out its source's finished front matter" do
      expect(front_matter_report({ "text" => "爱", "sense_id" => love.id }))
        .not_to include("(title)")
    end

    it "sums the snippet up" do
      expect(report(resolved(love), title: "Love"))
        .to match(/\ASnippet \d+ "Love" \(list .+\): review, 1 matched$/)
    end

    it "shows the source title's translation" do
      source = create(:source, title: "春节", title_translation: "Spring")
      snippet = create(:snippet, source:)

      expect(described_class.call(snippet))
        .to include("Translations:\n  source #{source.id} title 春节: Spring")
    end

    it "flags a missing heading translation" do
      snippet = create(:snippet, heading: "习俗")

      expect(described_class.call(snippet))
        .to include("  snippet #{snippet.id} heading 习俗: missing")
    end

    it "leaves out the heading line when there is no heading" do
      snippet = create(:snippet, heading: nil)

      expect(described_class.call(snippet)).not_to include("heading")
    end

    it "lists the unresolved words with their reasons" do
      token = { "text" => "爱", "outcome" => "unresolved", "note" => "?" }

      expect(report(token))
        .to match(/Unresolved:\n  sentence \d+ token 0 爱: \?/)
    end

    it "shows a noun with its article" do
      entry = create(
        :entry, language: "pt", headword: "casa", reading: nil, article: "a"
      )
      sense = create(:sense, entry:, gloss: "house")

      expect(report(resolved(sense))).to include("##{sense.id} a casa: house")
    end

    it "lists the senses the snippet created" do
      sense = love

      expect(report(resolved(sense, "created")))
        .to include("Created:\n  ##{sense.id} 爱 ài: to love")
    end

    it "shows each sentence token by token" do
      sense = love

      expect(report(resolved(sense), { "text" => "。" }))
        .to include("  0 爱 → ##{sense.id} 爱 ài: to love [matched]\n  1 。")
    end

    it "shows a traditional form that differs from the headword" do
      sense = love
      sense.update!(traditional: "愛")

      expect(report(resolved(sense)))
        .to include("  0 爱 → ##{sense.id} 爱 (愛) ài: to love [matched]")
    end

    it "leaves out a traditional form that matches the headword" do
      sense = love
      sense.update!(traditional: "爱")

      expect(report(resolved(sense))).to include("##{sense.id} 爱 ài: to love")
    end

    it "shows a finished token without an outcome" do
      sense = love

      expect(report({ "text" => "爱", "sense_id" => sense.id }))
        .to end_with("  0 爱 → ##{sense.id} 爱 ài: to love")
    end

    it "lists a skipped word once with its reason and first place" do
      token = { "text" => "爱", "skip" => "foreign" }

      expect(report(token, token))
        .to match(/Skipped:\n  爱: foreign \(2, first at sentence \d+ token 0\)/)
    end

    it "lists a word cut differently elsewhere in its source" do
      snippet = snippet_of([{ "text" => "天" }, { "text" => "上" }])
      other = create(:snippet, source: snippet.source)
      create(:snippet_sentence, snippet: other, tokens: [{ "text" => "天上" }])

      expect(described_class.call(snippet))
        .to include("Cut differently:\n  天上: cut 天 + 上")
    end

    it "lists a curriculum word the snippet cuts" do
      curriculum_word("天上")
      snippet = snippet_of([{ "text" => "天" }, { "text" => "上" }])
      snippet.sentences.sole.update!(body: "天上")

      expect(described_class.call(snippet))
        .to include("Curriculum words cut:\n  天上: cut 天 + 上")
    end

    it "leaves a skipped word out of its sentence's tokens" do
      expect(report({ "text" => "爱", "skip" => "foreign" }))
        .not_to include("  0 爱")
    end

    it "shows a sense without a reading" do
      entry = create(:entry, language: "pt", headword: "casa", reading: nil)
      sense = create(:sense, entry:, gloss: "house")

      expect(report(resolved(sense))).to include("##{sense.id} casa: house")
    end

    it "shows a word not yet resolved" do
      expect(report({ "text" => "爱" })).to end_with("  0 爱: not resolved yet")
    end

    it "numbers each sentence out of the snippet's" do
      snippet = snippet_of([], [])
      sentence = snippet.sentences.last

      expect(described_class.call(snippet))
        .to include("Sentence #{sentence.id} (2/2): 我爱你。")
    end

    it "shows only the sentences from `from:` to `to:`" do
      snippet = snippet_of([], [], [], [])

      expect(described_class.call(snippet, from: 2, to: 3).scan(%r{\(\d/4\)}))
        .to eq(["(2/4)", "(3/4)"])
    end

    it "lists only the window's unresolved words" do
      token = { "text" => "爱", "outcome" => "unresolved", "note" => "?" }
      snippet = snippet_of([token], [])

      expect(described_class.call(snippet, from: 2))
        .not_to include("Unresolved")
    end

    it "lists the senses created anywhere in the snippet" do
      sense = love
      snippet = snippet_of([resolved(sense, "created")], [])

      expect(described_class.call(snippet, from: 2))
        .to include("Created:\n  ##{sense.id}")
    end
  end

  describe ".unused" do
    it "lists senses no list holds and no token points at" do
      sense = love

      expect(described_class.unused)
        .to eq("Unused senses:\n  ##{sense.id} 爱 ài: to love")
    end

    it "leaves out senses a token points at" do
      report(resolved(love))

      expect(described_class.unused).to eq("")
    end

    it "leaves out senses a list holds" do
      create(:sense_membership)

      expect(described_class.unused).to eq("")
    end
  end

  describe ".call with respelled words" do
    def filipino_report(*tokens)
      snippet = create(:snippet, word_list: create(:word_list, language: "fil"))
      create(:snippet_sentence, snippet:, tokens:)
      described_class.call(snippet)
    end

    def spelled(text, headword, **rest)
      { "text" => text, "headword" => headword, **rest.stringify_keys }
    end

    it "lists a spelling once with how often it stands for a headword" do
      words = Array.new(2) { spelled("Sya", "siya") }

      expect(filipino_report(*words)).to include("Respelled:\n  sya → siya (2)")
    end

    it "lists each headword a spelling stands for" do
      words = [spelled("yung", "iyong"), spelled("yung", "iyon")]

      expect(filipino_report(*words)).to include("yung → iyong (1), iyon (1)")
    end

    it "marks a headword made for the spelling" do
      expect(filipino_report(spelled("sakin", "sa akin", outcome: "created")))
        .to include("sakin → sa akin (1) new")
    end

    it "leaves out a settled spelling" do
      entry = create(:entry, language: "fil", headword: "siya")
      create(:spelling, entry:, text: "sya")

      expect(filipino_report(spelled("sya", "siya")))
        .not_to include("Respelled:")
    end

    it "leaves out a skipped word" do
      expect(filipino_report(spelled("sya", "siya", skip: "foreign")))
        .not_to include("Respelled:")
    end
  end
end
