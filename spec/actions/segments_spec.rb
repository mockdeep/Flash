# frozen_string_literal: true

RSpec.describe Segments do
  # Each sentence answered as one word, but for its closing full stop,
  # unless `words` gives its words, each with a reading that fits.
  def answer(**words)
    llm.respond do |call|
      sentences =
        JSON.parse(call.prompt).map do |row|
          { id: row["id"], words: words_for(row["sentence"], words) }
        end
      { sentences: }
    end
  end

  def words_for(sentence, words)
    texts = words.fetch(sentence.to_sym) { [sentence.delete("。"), "。"] }
    texts.map { { text: it, script_reading: kana_reading(it) } }
  end

  def occurrences(text) = described_class.in("ja").occurrences(text)

  def prompted = llm.calls.map { JSON.parse(it.prompt).pluck("sentence") }

  describe ".in" do
    it "keeps a language's sentences in its own file" do
      answer
      occurrences("パン。")

      expect(described_class::DIR.join("ja.json")).to exist
    end
  end

  describe "#occurrences" do
    it "gives each word with its sentence" do
      answer

      expect(occurrences("パン。ご飯。")).to eq([["パン", "パン。"], ["ご飯", "ご飯。"]])
    end

    it "gives a verb with its endings as written" do
      answer("食べさせられた。": ["食べさせられた", "。"])

      expect(occurrences("食べさせられた。")).to eq([["食べさせられた", "食べさせられた。"]])
    end

    it "asks about every new sentence in one request" do
      answer
      occurrences("パン。ご飯。")

      expect(prompted).to eq([["パン。", "ご飯。"]])
    end

    it "asks about new sentences in batches" do
      answer
      occurrences((1..11).map { "文#{it}。" }.join)

      expect(prompted.map(&:size)).to eq([10, 1])
    end

    it "asks once about a sentence written twice" do
      answer
      occurrences("パン。パン。")

      expect(prompted).to eq([["パン。"]])
    end

    it "asks only about sentences it doesn't know" do
      answer
      occurrences("パン。")
      occurrences("パン。ご飯。")

      expect(prompted.last).to eq(["ご飯。"])
    end

    it "asks nothing when it knows every sentence" do
      answer
      occurrences("パン。")
      occurrences("パン。")

      expect(llm.calls.size).to eq(1)
    end

    it "asks nothing for a text of no sentences" do
      occurrences("\n")

      expect(llm.calls).to be_empty
    end

    it "falls back to runs of one script when the words don't rejoin" do
      answer("パンを食べた": ["パン", "を", "食べる"])

      expect(occurrences("パンを食べた").map(&:first)).to eq(["パン", "を", "食", "べた"])
    end
  end
end
