# frozen_string_literal: true

require "rails_helper"

RSpec.describe Flag do
  def token_sentence(sense)
    create(
      :snippet_sentence,
      tokens: [{ "text" => "花", "sense_id" => sense.id }],
    )
  end

  def token_flag(sense, user: create(:user))
    sentence = token_sentence(sense)
    described_class.for_token(user:, sentence:, index: 0, note: "Off")
  end

  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:note) }
  it { is_expected.to validate_length_of(:note).is_at_most(280) }

  it "trims its note" do
    expect(build(:flag, note: "  Off  ").note).to eq("Off")
  end

  it "keeps no answers when the card sent none" do
    answers = { options: [], typed: "" }

    expect(build(:flag, answers:).answers).to be_nil
  end

  it "keeps its answers' keys as written" do
    flag = build(:flag, answers: { correct: "flower" })

    expect(flag.answers).to eq("correct" => "flower")
  end

  it "takes the options a card shows" do
    answers = { options: ["a"] * 10, correct: "a" }

    expect(build(:flag, answers:)).to be_valid
  end

  it "refuses more options than a card shows" do
    answers = { options: ["a"] * 11 }

    expect(build(:flag, answers:)).not_to be_valid
  end

  it "refuses an answer longer than a card shows" do
    answers = { typed: "a" * 201 }

    expect(build(:flag, answers:)).not_to be_valid
  end

  it "copies its entry's term as it was flagged" do
    entry = create(:entry, language: "pt", headword: "casa", article: "a")

    expect(create(:flag, entry:).term).to eq("a casa")
  end

  it "copies its entry's reading" do
    entry = create(:entry, headword: "花", reading: "huā")

    expect(create(:flag, entry:).reading).to eq("huā")
  end

  it "copies its entry's language" do
    entry = create(:entry, language: "pt", headword: "casa")

    expect(create(:flag, entry:).language).to eq("pt")
  end

  it "keeps its copy when its entry goes" do
    flag = create(:flag)
    flag.entry.delete

    expect(flag.reload.term).to be_present
  end

  it "loses its entry when the entry goes" do
    flag = create(:flag)
    flag.entry.delete

    expect(flag.reload.entry).to be_nil
  end

  it "is removed with its user" do
    flag = create(:flag)

    expect { flag.user.destroy! }.to delete_record(flag)
  end

  describe ".for_card" do
    it "flags the card's entry" do
      card = create(:language_card, front: "花", back: "flower")
      flag = described_class.for_card(card, user: card.deck.user, note: "Off")

      expect(flag.entry).to eq(Entry.sole)
    end

    it "copies every gloss the card shows" do
      card = create(:language_card, front: "花", back: "flower; to spend")
      flag = described_class.for_card(card, user: card.deck.user, note: "Off")

      expect(flag.gloss).to eq("flower; to spend")
    end

    it "points at no one sense" do
      card = create(:language_card, front: "花", back: "flower")
      flag = described_class.for_card(card, user: card.deck.user, note: "Off")

      expect(flag.sense).to be_nil
    end
  end

  describe ".for_token" do
    it "flags the sense the token was given" do
      sense = create(:sense)

      expect(token_flag(sense).sense).to eq(sense)
    end

    it "flags the sense's entry" do
      sense = create(:sense)

      expect(token_flag(sense).entry).to eq(sense.entry)
    end

    it "copies the sense's gloss" do
      sense = create(:sense, gloss: "flower")

      expect(token_flag(sense).gloss).to eq("flower")
    end

    it "refuses a token with no sense" do
      sentence = create(:snippet_sentence, tokens: [{ "text" => "。" }])

      expect { described_class.for_token(sentence:, index: 0, note: "Off") }
        .to raise_error(ActiveRecord::RecordNotFound)
    end
  end

  it "takes one open flag per entry from a card" do
    flag = create(:flag)

    expect(build(:flag, user: flag.user, entry: flag.entry)).not_to be_valid
  end

  it "takes a new flag on an entry once the last is resolved" do
    flag = create(:flag, resolved_at: Time.current)

    expect(build(:flag, user: flag.user, entry: flag.entry)).to be_valid
  end

  it "takes another learner's flag on the same entry" do
    flag = create(:flag)

    expect(build(:flag, entry: flag.entry)).to be_valid
  end

  it "takes one open flag per word in a sentence" do
    flag = token_flag(create(:sense))
    flag.save!
    again = flag.dup

    expect(again).not_to be_valid
  end

  it "takes a flag on a word beside the entry's card flag" do
    sense = create(:sense)
    create(:flag, entry: sense.entry, user: user = create(:user))

    expect(token_flag(sense, user:)).to be_valid
  end

  describe ".in_page_order" do
    it "lists open flags first" do
      resolved = create(:flag, resolved_at: Time.current)
      open = create(:flag, user: resolved.user, created_at: 1.day.ago)

      expect(resolved.user.flags.in_page_order).to eq([open, resolved])
    end

    it "lists the newest first" do
      old = create(:flag, created_at: 1.day.ago)
      new = create(:flag, user: old.user)

      expect(old.user.flags.in_page_order).to eq([new, old])
    end
  end

  describe ".open_for_card" do
    it "finds the user's open flag on the card's entry" do
      card = create(:language_card, front: "花", back: "flower")
      user = card.deck.user
      flag = described_class.for_card(card, user:, note: "Off")
      flag.save!

      expect(described_class.open_for_card(user, card)).to eq(flag)
    end

    it "skips a resolved flag" do
      card = create(:language_card, front: "花", back: "flower")
      user = card.deck.user
      described_class
        .for_card(card, user:, note: "Off", resolved_at: Time.current).save!

      expect(described_class.open_for_card(user, card)).to be_nil
    end
  end
end
