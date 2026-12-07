# frozen_string_literal: true

RSpec.describe Backbones::Check do
  after { FileUtils.rm_rf(cache_dir) }

  def cache_dir = Rails.root.join("tmp/spec/check-#{Process.pid}")

  def level(code, strict)
    list = "Tale #{code}"

    { "code" => code, "list" => list, "strict" => strict }
  end

  def backbone(families: false)
    config = {
      "language" => "pt",
      "families" => families,
      "levels" => [level("B1", false), level("A1", true)],
      "recurring_words" => ["hospício"],
      "level_words" => { "A1" => ["louco"] },
      "title_words" => ["dr"],
    }

    Backbone.new("tale", config, dir: nil)
  end

  def answers(**given)
    llm.respond { lemma_answer(it, **given) }
  end

  def check(text, level: "A1", families: false, **given)
    answers(**given)

    check_only(text, level, families:)
  end

  def check_unanswered(text)
    llm.respond { { words: [] } }

    check_only(text, "A1")
  end

  def check_only(text, code, families: false)
    tale_list("A1", "a", "casa")
    tale_list("B1", "rua")
    lemmas = Lemmas.new(cache_dir.join("lemmas.json"), language: "pt")
    tale = backbone(families:)

    described_class.call(tale, tale.level(code), text, lemmas:)
  end

  def flagged(...) = check(...).flags.map(&:base)

  describe ".call" do
    it "counts the text's words" do
      expect(check("A casa. A rua.").words).to eq(4)
    end

    it "leaves names out of the count" do
      expect(check("A Ana.", Ana: { kind: "name" }).words).to eq(1)
    end

    it "asks about each word with its sentence" do
      check("A casa. A rua.")

      expect(llm.calls.sole.prompt).to include('"sentence":"A rua."')
    end

    it "passes words listed at the level" do
      expect(flagged("A casa.")).to eq([])
    end

    it "passes words listed below the level" do
      expect(flagged("A casa.", level: "B1")).to eq([])
    end

    it "flags words listed above the level" do
      expect(flagged("A rua.")).to eq(["rua"])
    end

    it "gives the level a flagged word is listed at" do
      expect(check("A rua.").flags.sole.listed).to eq("B1")
    end

    it "flags words no list holds" do
      expect(check("O cão.").flags.map(&:listed)).to eq([nil, nil])
    end

    it "counts the forms a flagged word is written in" do
      result = check("Ruas. A rua. Ruas.", Ruas: { lemmas: ["rua"] })

      expect(result.flags.sole.forms).to eq("Ruas" => 2, "rua" => 1)
    end

    it "passes a form a list holds as written" do
      expect(flagged("Casa.", Casa: { lemmas: ["casar"] })).to eq([])
    end

    it "passes a word under another headword a list holds" do
      given = { Casinha: { alternatives: ["casa"] } }

      expect(flagged("Casinha.", **given)).to eq([])
    end

    it "flags only the parts of a word above the level" do
      expect(flagged("Narua.", Narua: { lemmas: ["a", "rua"] })).to eq(["rua"])
    end

    it "passes names" do
      expect(flagged("Ana.", Ana: { kind: "name" })).to eq([])
    end

    it "passes interjections" do
      expect(flagged("Ah!", Ah: { kind: "interjection" })).to eq([])
    end

    it "passes numerals" do
      expect(flagged("XII.", XII: { kind: "numeral" })).to eq([])
    end

    it "passes recurring story words" do
      expect(flagged("O hospício.", level: "B1")).to eq(["o"])
    end

    it "passes a level's own story words at that level" do
      expect(flagged("A louco.")).to eq([])
    end

    it "flags a level's own story words at other levels" do
      expect(flagged("A louco.", level: "B1")).to eq(["louco"])
    end

    it "passes a title before a name" do
      expect(flagged("A Dr Ana.", Ana: { kind: "name" })).to eq([])
    end

    it "flags a title before anything else" do
      expect(flagged("A casa dr.")).to eq(["dr"])
    end

    it "flags a word that only shares a listed word's other headword" do
      given = { casa: { alternatives: ["cas"] } }
      found = flagged("Casar.", Casar: { alternatives: ["cas"] }, **given)

      expect(found).to eq(["casar"])
    end

    it "passes it when the backbone matches by family" do
      given = { casa: { alternatives: ["cas"] }, families: true }
      found = flagged("Casar.", Casar: { alternatives: ["cas"] }, **given)

      expect(found).to eq([])
    end

    it "holds a family to its word's level" do
      given = { rua: { alternatives: ["ru"] }, families: true }
      found = flagged("Ruar.", Ruar: { alternatives: ["ru"] }, **given)

      expect(found).to eq(["ruar"])
    end

    it "asks nothing about the lists unless it matches by family" do
      check("A casa.")

      expect(llm.calls.size).to eq(1)
    end

    it "passes the words of a phrase listed at the level" do
      tale_list("A1", "em cima")

      expect(flagged("A casa em cima.")).to eq([])
    end

    it "matches a phrase's words by their base forms" do
      tale_list("A1", "ficar em cima")

      expect(flagged("Fica em cima.", Fica: { lemmas: ["ficar"] })).to eq([])
    end

    it "flags the words of a phrase listed above the level" do
      tale_list("B1", "em cima")

      expect(flagged("A casa em cima.")).to eq(["cima", "em"])
    end

    it "flags words that only begin a listed phrase" do
      tale_list("A1", "em cima")

      expect(flagged("A casa em.")).to eq(["em"])
    end

    it "passes a reflexive verb's bare verb" do
      tale_list("A1", "se chamar")

      expect(flagged("A chamar.")).to eq([])
    end

    it "orders flags by the level they're listed at, unlisted last" do
      expect(flagged("O cão rua.")).to eq(["rua", "cão", "o"])
    end

    it "gives the forms no answer covered" do
      expect(check_unanswered("A casa.").unknown).to eq(["A", "casa"])
    end
  end

  describe "Result#clean?" do
    it "is clean at a strict level with nothing above it" do
      expect(check("A casa.")).to be_clean
    end

    it "is not clean at a strict level with words above it" do
      expect(check("A rua.")).not_to be_clean
    end

    it "is not clean at a strict level with forms unanswered" do
      expect(check_unanswered("A casa.")).not_to be_clean
    end

    it "is clean at a level that only reports" do
      expect(check("O cão.", level: "B1")).to be_clean
    end
  end

  describe ".call in Japanese" do
    def cuts
      {
        "パンを食べさせました。" => ["パン", "を", "食べさせました", "。"],
        "肉を食べた。" => ["肉", "を", "食べた", "。"],
      }
    end

    def lemmas_given
      {
        食べさせました: { lemmas: ["食べる", "させる"] },
        食べた: { lemmas: ["食べる"] },
      }
    end

    def answer_japanese(call)
      unless call.system.start_with?("You segment")
        return lemma_answer(call, **lemmas_given)
      end

      sentences =
        JSON.parse(call.prompt).map do |row|
          { id: row["id"], words: cut_words(row["sentence"]) }
        end
      { sentences: }
    end

    def cut_words(sentence)
      cuts[sentence].map { { text: it, script_reading: kana_reading(it) } }
    end

    def japanese_list(*headwords)
      list = create(:word_list, name: "Tale N5", language: "ja")
      headwords.each do |headword|
        sense = create(:sense, entry: create(:entry, language: "ja", headword:))
        create(:sense_membership, word_list: list, sense:)
      end
    end

    def japanese_check(text, *listed)
      japanese_list("を", "食べる", *listed)
      llm.respond { answer_japanese(it) }
      level = { "code" => "N5", "list" => "Tale N5", "strict" => true }
      config = { "language" => "ja", "levels" => [level] }
      tale = Backbone.new("tale", config, dir: nil)
      lemmas = Lemmas.new(cache_dir.join("lemmas.json"), language: "ja")

      described_class.call(tale, tale.level("N5"), text, lemmas:)
    end

    def flagged_in_japanese(...) = japanese_check(...).flags.map(&:base)

    it "passes a verb whose base forms the lists hold" do
      expect(flagged_in_japanese("パンを食べさせました。", "パン", "させる")).to eq([])
    end

    it "flags an ending the lists don't hold" do
      expect(flagged_in_japanese("パンを食べさせました。", "パン")).to eq(["させる"])
    end

    it "flags a word above the level" do
      expect(flagged_in_japanese("肉を食べた。")).to eq(["肉"])
    end

    it "counts the words of each sentence" do
      expect(japanese_check("パンを食べさせました。\n肉を食べた。").words).to eq(6)
    end
  end
end
