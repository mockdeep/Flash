# frozen_string_literal: true

require "rails_helper"

RSpec.describe Language do
  describe ".for" do
    it "finds a language whose texts can only be segmented" do
      expect(described_class.for("ja")).to be(Language::JAPANESE)
    end
  end

  describe ".supported?" do
    it "is false for a language whose texts can only be segmented" do
      expect(described_class.supported?("ja")).to be(false)
    end
  end

  describe "#partitioned?" do
    def partitioned?(words) = Language::MANDARIN.partitioned?("我爱你。", words)

    it "is true when the words rejoin to the text" do
      expect(partitioned?(["我", "爱", "你", "。"])).to be(true)
    end

    it "ignores punctuation the words leave out" do
      expect(partitioned?(["我", "爱你"])).to be(true)
    end

    it "is false when a character is dropped" do
      expect(partitioned?(["我", "你"])).to be(false)
    end

    it "is false when a character is substituted" do
      expect(partitioned?(["我", "愛", "你"])).to be(false)
    end
  end

  describe "Japanese's form check" do
    def fits?(text, form) = Language::JAPANESE.form_fits.call(text, form)

    it "accepts a dictionary form keeping the text's kanji" do
      expect(fits?("食べました", "食べる")).to be(true)
    end

    it "accepts a kana form for a word written in kana" do
      expect(fits?("たべた", "たべる")).to be(true)
    end

    it "refuses kanji the text writes in kana" do
      expect(fits?("たべた", "食べる")).to be(false)
    end

    it "refuses a form that drops the text's kanji" do
      expect(fits?("食べた", "たべる")).to be(false)
    end

    it "refuses a blank form" do
      expect(fits?("は", "")).to be(false)
    end
  end

  describe "Japanese's word characters" do
    it "counts kanji, kana and the long vowel mark" do
      chars = Language::JAPANESE.word_chars("「コーヒーを飲む。」")

      expect(chars).to eq("コーヒーを飲む")
    end
  end
end
