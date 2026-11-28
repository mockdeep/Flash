# frozen_string_literal: true

require "rails_helper"

RSpec.describe StarredWords do
  def starred(language: "zh")
    described_class.new(user: default_user, language:)
  end

  def sense_for(headword, reading: "huā", language: "zh")
    entry = Entry.find_or_create_by!(language:, headword:, reading:)
    create(:sense, entry:)
  end

  def sentence_using(sense, source: create(:source), position: 1)
    tokens = [{ "text" => "花", "sense_id" => sense.id }]
    snippet = create(:snippet, source:)
    create(:snippet_sentence, snippet:, source:, position:, tokens:)
  end

  describe "#words" do
    it "lists the starred headwords newest first" do
      sense_for("花")
      sense_for("书", reading: "shū")
      create(:star, user: default_user, headword: "花", created_at: 2.days.ago)
      create(:star, user: default_user, headword: "书", created_at: 1.day.ago)

      expect(starred.words.map(&:headword)).to eq(["书", "花"])
    end

    it "holds every entry of the headword" do
      sense_for("行", reading: "xíng")
      sense_for("行", reading: "háng")
      create(:star, user: default_user, headword: "行")

      readings = starred.words.sole.entries.map(&:reading)
      expect(readings).to eq(["xíng", "háng"])
    end

    it "leaves out a headword the compendium no longer has" do
      create(:star, user: default_user, headword: "花")

      expect(starred.words).to be_empty
    end

    it "leaves out another language's stars" do
      sense_for("花")
      create(:star, user: default_user, headword: "花")

      expect(starred(language: "pt").words).to be_empty
    end

    it "leaves out another user's stars" do
      sense_for("花")
      create(:star, headword: "花")

      expect(starred.words).to be_empty
    end
  end

  describe "#examples" do
    it "gives a sense's sentences" do
      sense = sense_for("花")
      sentence = sentence_using(sense)
      create(:star, user: default_user, headword: "花")

      expect(starred.examples(sense)).to eq([sentence])
    end

    it "gives at most three" do
      sense = sense_for("花")
      source = create(:source)
      4.times { sentence_using(sense, source:, position: it) }
      create(:star, user: default_user, headword: "花")

      expect(starred.examples(sense).size).to eq(3)
    end

    it "gives the oldest text's first" do
      sense = sense_for("花")
      older = sentence_using(sense)
      sentence_using(sense)
      create(:star, user: default_user, headword: "花")

      expect(starred.examples(sense).first).to eq(older)
    end

    it "leaves out a text the user may not read" do
      sense = sense_for("花")
      list = create(:word_list, user: create(:user))
      sentence_using(sense, source: create(:source, word_list: list))
      create(:star, user: default_user, headword: "花")

      expect(starred.examples(sense)).to be_empty
    end

    it "gives none for a sense no sentence uses" do
      sense = sense_for("花")
      create(:star, user: default_user, headword: "花")

      expect(starred.examples(sense)).to be_empty
    end

    it "gives none with no text to read" do
      sense = sense_for("花")
      create(:star, user: default_user, headword: "花")
      sentence_using(sense).source.word_list.update!(user: create(:user))

      expect(starred.examples(sense)).to be_empty
    end
  end
end
