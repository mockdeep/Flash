# frozen_string_literal: true

RSpec.describe Backbones::Coverage do
  # The fixture backbone, its A1 list holding casa, a and velha, which the
  # original and the A1 texts all write and the B1 text writes only a of.
  def coverage
    tale_backbone
    tale_list("A1", "casa", "a", "velha")
    llm.respond { lemma_answer(it) }

    described_class.call("tale", "A1")
  end

  describe ".call" do
    it "names the list and its size" do
      expect(coverage.first).to eq("Tale A1: 3 words")
    end

    it "counts the listed words each version uses" do
      expect(coverage.second).to eq("  original   3 (100%)")
    end

    it "says what a version loses and gains against the one above" do
      expect(coverage.third).to eq("  B1         1 (33%)  lost 2, gained 0")
    end

    it "counts the words by the list's categories" do
      row = "(none)                          3        1        3 of 3"

      expect(coverage.last).to eq(row)
    end

    it "leaves out a version with no text written" do
      tale_backbone
      FileUtils.rm_rf(backbone_copies.join("tale/B1"))

      expect(coverage).not_to include(a_string_starting_with("  B1"))
    end
  end
end
