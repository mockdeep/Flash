# frozen_string_literal: true

require "rails_helper"

RSpec.describe Sense do
  it { is_expected.to belong_to(:entry) }
  it { is_expected.to have_many(:sense_memberships).dependent(:destroy) }
  it { is_expected.to have_many(:word_lists).through(:sense_memberships) }
  it { is_expected.to have_many(:sense_examples).dependent(:destroy) }
  it { is_expected.to have_many(:sense_distractors).dependent(:delete_all) }
  it { is_expected.to have_many(:skill_scores).dependent(:delete_all) }

  it { is_expected.to validate_presence_of(:gloss) }

  describe ".used" do
    it "includes a sense a list holds" do
      sense = create(:sense_membership).sense

      expect(described_class.used).to eq([sense])
    end

    it "includes a sense a snippet's token points at" do
      sense = create(:sense)
      create(:snippet_sentence, tokens: [{ text: "爱", sense_id: sense.id }])

      expect(described_class.used).to eq([sense])
    end

    it "leaves out a sense nothing uses" do
      create(:sense)

      expect(described_class.used).to be_empty
    end
  end

  describe "#shown_gloss" do
    it "is the gloss for a word without an article" do
      sense = create(:sense, gloss: "flower")

      expect(sense.shown_gloss).to eq("flower")
    end

    it "puts the before a noun's gloss" do
      entry = create(:entry, language: "pt", article: "a")

      expect(create(:sense, entry:, gloss: "house").shown_gloss)
        .to eq("the house")
    end

    it "leaves the off a gloss English says bare" do
      entry = create(:entry, language: "pt", article: "a")
      sense = create(:sense, entry:, gloss: "Monday", bare_gloss: true)

      expect(sense.shown_gloss).to eq("Monday")
    end

    def each_kind_of_gloss
      noun = create(:entry, language: "pt", article: "a")
      [
        create(:sense, gloss: "flower"),
        create(:sense, entry: noun, gloss: "house"),
        create(:sense, entry: noun, gloss: "Monday", bare_gloss: true),
      ]
    end

    it "agrees with the SQL a card's back is built from" do
      senses = each_kind_of_gloss
      shown = described_class.joins(:entry).order(:id)
        .pluck(Arel.sql(described_class::SHOWN_GLOSS))

      expect(shown).to eq(senses.map(&:shown_gloss))
    end
  end

  it "is unique on gloss within an entry" do
    sense = create(:sense, gloss: "flower")

    expect(build(:sense, entry: sense.entry, gloss: "flower")).not_to be_valid
  end

  it "allows a gloss again under another traditional form" do
    sense = create(:sense, gloss: "imagination", traditional: "想像")
    other = build(
      :sense, entry: sense.entry, gloss: "imagination", traditional: "想象"
    )

    expect(other).to be_valid
  end

  it "is unique on gloss within an entry and traditional form" do
    sense = create(:sense, gloss: "imagination", traditional: "想像")
    other = build(
      :sense, entry: sense.entry, gloss: "imagination", traditional: "想像"
    )

    expect(other).not_to be_valid
  end
end
