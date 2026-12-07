# frozen_string_literal: true

require "rails_helper"

RSpec.describe Lexicon do
  describe ".for" do
    it "finds a language's own lexicon" do
      expect(described_class.for("de")).to eq(described_class::GERMAN)
    end

    it "files Filipino words under its own categories" do
      expect(described_class.for("fil").categories).to include("marker")
    end

    it "shows Japanese words with their kana" do
      expect(described_class.for("ja").script_readings).to be(true)
    end

    it "gives any other language no script readings" do
      expect(described_class.for("ko").script_readings).to be(false)
    end

    it "gives any other language a plain one" do
      expect(described_class.for("ko").articles).to be_empty
    end
  end
end
