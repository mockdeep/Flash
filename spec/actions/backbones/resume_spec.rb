# frozen_string_literal: true

RSpec.describe Backbones::Resume do
  def pass = { verdict: "PASS", problems: [] }

  def problem
    { quote: "A", category: "story", why: "Unclear", replacement: "O" }
  end

  # Every draft is the text given, and every review the one given.
  def answer(text, review = pass)
    llm.respond do |call|
      if lemma_call?(call)
        lemma_answer(call)
      elsif review_call?(call)
        review
      else
        { title: "Casa", translation: "House", text: }
      end
    end
  end

  def rework_log = "Review 2: REWORK\n#{[problem].to_json}\n"

  # The fixture backbone with chapter II's B1 draft stopped, saying why.
  def stopped(text, why, log = "")
    backbone = tale_backbone
    tale_list("A1", "casa", "a")
    tale_list("B1", "rua")
    backbone.draft_path(b1(backbone), "II").write("#{text}\n")
    backbone.trouble_path(b1(backbone), "II").write(<<~TEXT)
      # II B1: #{why}

      Title: Rua
      Translation: Street

      #{log}
    TEXT
    backbone
  end

  def reworked = stopped("A rua.", Backbones::Write::LAST_REWORK, rework_log)
  def b1(backbone) = backbone.level("B1")
  def resume(*) = described_class.call("tale", "II", "B1", *)

  def writer_prompts
    llm.calls.reject { lemma_call?(it) || review_call?(it) }
      .map { JSON.parse(it.prompt) }
  end

  describe ".call" do
    it "saves the resumed draft as the text" do
      backbone = reworked
      answer("A rua.")
      resume("fixed")

      expect(backbone.text_path(b1(backbone), "II").read).to eq("A rua.\n")
    end

    it "keeps the stopped draft's title" do
      backbone = reworked
      answer("A rua.")
      resume("fixed")

      expect(backbone.heading_title("B1", "II")).to eq("Rua")
    end

    it "takes the stopped draft away once it is written" do
      backbone = reworked
      answer("A rua.")
      resume("fixed")

      expect(backbone.draft_path(b1(backbone), "II")).not_to exist
    end

    it "says what became of the text, then its heading" do
      reworked
      answer("A rua.")
      heading = ["Headings to look over:", "  II B1: Rua (Street)"]

      expect(resume("fixed")).to eq(["II B1: written", "", *heading])
    end

    it "gives the writer the problems of the REWORK it stopped on" do
      reworked
      answer("A rua.")
      resume

      expect(writer_prompts.first["feedback"])
        .to eq("problems" => [problem.stringify_keys])
    end

    it "leaves those problems out once a person has fixed them" do
      reworked
      answer("A rua.")
      resume("fixed")

      expect(writer_prompts).to be_empty
    end

    it "applies no review to a draft that stopped on its words" do
      stopped("A rua.", "above the level after 3 rounds: velha", rework_log)
      answer("A rua.")
      resume

      expect(writer_prompts).to be_empty
    end

    it "stops again when the draft still has words above the level" do
      stopped("A velha rua.", "above the level after 3 rounds: velha")
      answer("A velha rua.")

      why = "above the level after 3 rounds: velha"

      expect(resume).to eq(["II B1: stopped, #{why}"])
    end

    it "refuses a text with no stopped draft" do
      tale_backbone

      expect { resume }
        .to raise_error(ArgumentError, "No stopped draft for II B1")
    end
  end
end
