# frozen_string_literal: true

RSpec.describe Decks::Complete do
  def sense_of(card, gloss)
    card.deck.word_list.senses.find_by!(gloss:)
  end

  def streaks
    SkillScore.pluck(:correct_streak)
  end

  def share_senses(deck, other)
    sense = deck.word_list.senses.sole
    other.word_list.sense_memberships.create!(sense:, position: 1)
  end

  describe "on a language deck's common senses" do
    it "finishes them" do
      card = create(:language_card)
      common = curriculum_sense(card, "another meaning")

      described_class.call(card.deck)

      expect(SkillScore.find_by!(sense: common).correct_streak)
        .to eq(Deck::LEVELS)
    end
  end

  describe "on a flat deck" do
    it "finishes every card" do
      deck = create(:deck)
      create(:basic_card, deck:, correct_streak: 1)

      described_class.call(deck)

      expect(deck.cards.pluck(:correct_streak)).to eq([Deck::LEVELS])
    end

    it "keeps a streak already past the last level" do
      deck = create(:deck)
      create(:basic_card, deck:, correct_streak: 5)

      described_class.call(deck)

      expect(deck.cards.pluck(:correct_streak)).to eq([5])
    end

    it "counts a card never viewed as viewed" do
      deck = create(:deck)
      create(:basic_card, deck:, view_count: 0)

      described_class.call(deck)

      expect(deck.cards.pluck(:view_count)).to eq([1])
    end

    it "leaves a viewed card's count alone" do
      deck = create(:deck)
      create(:basic_card, deck:, view_count: 4)

      described_class.call(deck)

      expect(deck.cards.pluck(:view_count)).to eq([4])
    end
  end

  describe "on a language deck" do
    it "finishes every sense in the list" do
      deck = create(:reading_deck)
      create(:language_card, deck:, back: "he; him")

      described_class.call(deck)

      expect(streaks).to eq([Deck::LEVELS, Deck::LEVELS])
    end

    it "finishes a sense part way there" do
      deck = create(:reading_deck)
      card = create(:language_card, deck:, back: "he")
      create(:skill_score, sense: sense_of(card, "he"), correct_streak: 1)

      described_class.call(deck)

      expect(streaks).to eq([Deck::LEVELS])
    end

    it "keeps a streak already past the last level" do
      deck = create(:reading_deck)
      card = create(:language_card, deck:, back: "he")
      create(:skill_score, sense: sense_of(card, "he"), correct_streak: 5)

      described_class.call(deck)

      expect(streaks).to eq([5])
    end

    it "counts a sense never viewed as viewed" do
      deck = create(:reading_deck)
      create(:language_card, deck:, back: "he")

      described_class.call(deck)

      expect(SkillScore.pluck(:view_count)).to eq([1])
    end

    it "leaves a viewed sense's count alone" do
      deck = create(:reading_deck)
      card = create(:language_card, deck:, back: "he")
      create(:skill_score, sense: sense_of(card, "he"), view_count: 4)

      described_class.call(deck)

      expect(SkillScore.pluck(:view_count)).to eq([4])
    end

    it "scores the deck's owner" do
      deck = create(:reading_deck, user: create(:user))
      create(:language_card, deck:)

      described_class.call(deck)

      expect(SkillScore.pluck(:user_id)).to eq([deck.user_id])
    end

    it "finishes the words in the owner's other decks" do
      deck = create(:language_card).deck
      other = create(:reading_deck)
      share_senses(deck, other)

      described_class.call(deck)

      expect(other.all_done?).to be(true)
    end

    it "does nothing over an empty list" do
      deck = create(:reading_deck)

      expect { described_class.call(deck) }.not_to change(SkillScore, :count)
    end
  end
end
