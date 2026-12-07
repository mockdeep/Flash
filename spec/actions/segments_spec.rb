# frozen_string_literal: true

RSpec.describe Segments do
  # Each sentence answered as one word studied under itself, but for its
  # closing full stop, unless `words` gives its words as [text, headword] pairs.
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
    pairs = words.fetch(sentence.to_sym) { [sentence.delete("。"), "。"] }
    pairs.map { |text, headword = text| { text:, headword: } }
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

    it "gives a word under the form it studies under" do
      answer("食べた。": [["食べた", "食べる"], ["。"]])

      expect(occurrences("食べた。")).to eq([["食べる", "食べた。"]])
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

    it "falls back to runs of one script when a form drops the kanji" do
      answer("パンを食べた": [["パン"], ["を"], ["食べた", "たべる"]])

      expect(occurrences("パンを食べた").map(&:first)).to eq(["パン", "を", "食", "べた"])
    end
  end
end
