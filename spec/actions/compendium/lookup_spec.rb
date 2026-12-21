# frozen_string_literal: true

require "rails_helper"

RSpec.describe Compendium::Lookup do
  def lookup(query, lexicon = Lexicon::MANDARIN)
    described_class.call(query, lexicon)
  end

  def flower(gloss: "flower")
    create(:sense, entry: create(:entry, headword: "花", reading: "huā"), gloss:)
  end

  describe ".call" do
    it "finds a headword that reads like a gloss" do
      entry = create(:entry, language: "pt", headword: "casa", reading: nil)
      create(:sense, entry:, gloss: "house")

      expect(lookup("casa", Lexicon::PORTUGUESE)).to start_with("casa ")
    end

    it "shows a noun with its article" do
      entry = create(
        :entry, language: "pt", headword: "casa", reading: nil, article: "a"
      )
      create(:sense, entry:, gloss: "house")

      expect(lookup("casa", Lexicon::PORTUGUESE)).to start_with("a casa ")
    end

    it "keeps to the language asked about" do
      entry = create(:entry, language: "pt", headword: "flor", reading: nil)
      create(:sense, entry:, gloss: "flower")

      expect(lookup("flower")).to eq("Nothing matches flower")
    end

    it "shows each entry for a headword with its senses" do
      sense = flower
      entry = sense.entry

      expect(lookup("花")).to start_with(
        "花 huā (entry ##{entry.id})\n  ##{sense.id} flower; lists: none",
      )
    end

    it "shows a sense's traditional form" do
      sense = flower(gloss: "flower")
      sense.update!(traditional: "花")

      expect(lookup("花")).to include("flower; traditional: 花; lists")
    end

    it "marks a sense English says without the" do
      flower(gloss: "flower").update!(bare_gloss: true)

      expect(lookup("花")).to include("flower; no \"the\"; lists")
    end

    it "finds senses by their gloss" do
      sense = flower

      expect(lookup("flow")).to include("##{sense.id} flower")
    end

    it "names the lists that hold a sense, with its category there" do
      sense = flower
      list = create(:word_list, name: "HSK 2")
      create(:sense_membership, sense:, word_list: list, category: "noun")

      expect(lookup("花")).to include("lists: HSK 2 (noun)")
    end

    it "marks a membership not yet categorized" do
      create(:sense_membership, sense: flower, category: nil)

      expect(lookup("花")).to include("(uncategorized)")
    end

    it "counts the snippet sentences that point at a sense" do
      tokens = [{ "text" => "花", "sense_id" => flower.id }]
      create(:snippet_sentence, tokens:)

      expect(lookup("花")).to end_with("snippet sentences: 1")
    end

    it "says when nothing matches" do
      expect(lookup("花")).to eq("Nothing matches 花")
    end
  end
end
