# frozen_string_literal: true

RSpec.describe Furigana do
  describe ".pairs" do
    it "reads a run of kanji and leaves the word's kana bare" do
      expect(described_class.pairs("食べた", "たべた"))
        .to eq([["食", "た"], ["べた", nil]])
    end

    it "reads each run of kanji apart" do
      expect(described_class.pairs("食べ物", "たべもの"))
        .to eq([["食", "た"], ["べ", nil], ["物", "もの"]])
    end

    it "leaves a word with no reading bare" do
      expect(described_class.pairs("食べた", nil)).to eq([["食べた", nil]])
    end

    it "leaves a word bare when its reading doesn't fit" do
      expect(described_class.pairs("食べた", "のんだ")).to eq([["食べた", nil]])
    end
  end

  describe ".fits?" do
    it "is true for a reading that keeps the word's kana" do
      expect(described_class.fits?("食べた", "たべた")).to be(true)
    end

    it "is false for a reading that changes the word's kana" do
      expect(described_class.fits?("食べた", "たべて")).to be(false)
    end
  end
end
