# frozen_string_literal: true

require "rails_helper"

RSpec.describe Card do
  it { is_expected.to belong_to(:deck) }
  it { is_expected.to validate_presence_of(:correct_count) }
  it { is_expected.to validate_presence_of(:correct_streak) }
  it { is_expected.to validate_presence_of(:deck_id) }
  it { is_expected.to validate_presence_of(:view_count) }

  describe ".done" do
    it "returns cards with correct_streak at or above the given round" do
      deck = create(:deck)
      done_card = create(:basic_card, :done, deck:)
      create(:basic_card, deck:)

      expect(deck.cards.done(1)).to eq([done_card])
    end

    it "respects a custom round argument" do
      deck = create(:deck, round: 3)
      done_card = create(:basic_card, deck:, correct_streak: 3)
      create(:basic_card, deck:, correct_streak: 2)

      expect(deck.cards.done(3)).to eq([done_card])
    end
  end

  describe ".not_done" do
    it "returns cards with correct_streak below the given round" do
      deck = create(:deck)
      not_done_card = create(:basic_card, deck:)
      create(:basic_card, :done, deck:)

      expect(deck.cards.not_done(1)).to eq([not_done_card])
    end

    it "respects a custom round argument" do
      deck = create(:deck, round: 3)
      not_done_card = create(:basic_card, deck:, correct_streak: 2)
      create(:basic_card, deck:, correct_streak: 3)

      expect(deck.cards.not_done(3)).to eq([not_done_card])
    end
  end

  describe ".ordered" do
    it "returns cards ordered by id" do
      deck = create(:deck)
      card1 = create(:basic_card, deck:)
      card2 = create(:basic_card, deck:)

      expect(deck.cards.ordered).to eq([card1, card2])
    end
  end

  describe ".answer_options" do
    it "reads each card's back, reading and front in the scope" do
      deck = create(:deck)
      create(:basic_card, deck:, front: "F", back: "Paris", reading: "pa-ree")
      excluded = create(:basic_card, deck:, back: "London")
      scope = deck.cards.where.not(id: excluded.id)

      expect(scope.answer_options).to eq([["Paris", "pa-ree", "F"]])
    end
  end

  describe "#decoys" do
    it "pairs each distractor with no reading or front" do
      card = create(:basic_card, distractors: ["happy"])

      expect(card.decoys).to eq([["happy", nil, nil]])
    end
  end

  describe "#done?" do
    it "returns true once the card is finished" do
      card = create(:basic_card, correct_streak: Deck::LEVELS)

      expect(card.done?).to be(true)
    end

    it "returns false while the card is unfinished" do
      deck = create(:deck, round: 4)
      card = create(:basic_card, deck:, correct_streak: Deck::LEVELS - 1)

      expect(card.done?).to be(false)
    end
  end

  describe "#homograph?" do
    it "is false for a flat card, whose front is unique in its deck" do
      card = create(:basic_card, front: "过")

      expect(card.homograph?).to be(false)
    end
  end

  describe "#example_word" do
    it "is nil for a flat card" do
      card = create(:basic_card)

      expect(card.example_word).to be_nil
    end
  end

  describe "content from the card's own columns" do
    it "reads the front" do
      card = create(:basic_card, front: "明白")

      expect(card.front).to eq("明白")
    end

    it "reads a semicolon back rejoined from its glosses" do
      card = create(:basic_card, back: "understand;clear")

      expect(card.back).to eq("understand; clear")
    end

    it "reads the distractors from card_distractors" do
      card = create(:basic_card, distractors: ["happy", "run"])

      expect(card.distractors).to contain_exactly("happy", "run")
    end

    it "reads reading and category" do
      card = create(:basic_card, reading: "míngbai")

      expect(card).to have_attributes(reading: "míngbai", category: "General")
    end

    it "reads the example pair" do
      card = create(:basic_card, example_front: "ef", example_back: "eb")

      expect(card).to have_attributes(example_front: "ef", example_back: "eb")
    end
  end

  describe "#record_miss!" do
    it "records the chosen answer as a card distractor" do
      card = create(:basic_card)
      card.record_miss!("wrong")

      expect(card.card_distractors.pluck(:text)).to contain_exactly("wrong")
    end

    it "does not write sense_distractors" do
      card = create(:basic_card)

      expect { card.record_miss!("wrong") }
        .not_to change(SenseDistractor, :count)
    end

    it "records no distractor without a chosen answer" do
      card = create(:basic_card)
      card.record_miss!

      expect(card.card_distractors).to be_empty
    end
  end
end
