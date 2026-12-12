# frozen_string_literal: true

RSpec.describe Decks::Reset do
  def counters(deck)
    deck.cards.pick(:correct_count, :correct_streak, :view_count)
  end

  def share_senses(deck, other)
    sense = deck.word_list.senses.sole
    other.word_list.sense_memberships.create!(sense:, position: 1)
  end

  describe "on a flat deck" do
    it "zeroes every card's counters" do
      deck = create(:deck)
      create(:basic_card, :done, deck:, correct_count: 3, view_count: 4)

      described_class.call(deck)

      expect(counters(deck)).to eq([0, 0, 0])
    end

    it "clears when a card was last answered right" do
      deck = create(:deck)
      create(:basic_card, deck:, last_correct_at: Time.current)

      described_class.call(deck)

      expect(deck.cards.pick(:last_correct_at)).to be_nil
    end

    it "keeps remembered wrong answers" do
      deck = create(:deck)
      card = create(:basic_card, deck:)
      card.card_distractors.create!(text: "wrong")

      expect { described_class.call(deck) }
        .not_to change(CardDistractor, :count)
    end

    it "sends a music deck back to its first round" do
      deck = create(:music_deck, round: 3)

      expect { described_class.call(deck) }.to change_record(deck, :round).to(1)
    end
  end

  describe "on a language deck" do
    it "removes the owner's scores on the list's senses" do
      deck = create(:language_card, :done).deck

      expect { described_class.call(deck) }.to change(SkillScore, :count).to(0)
    end

    it "removes the owner's scores on the word's common senses" do
      card = create(:language_card)
      sense = curriculum_sense(card, "another meaning")
      create(:skill_score, sense:)

      expect { described_class.call(card.deck) }
        .to change(SkillScore, :count).to(0)
    end

    it "leaves another user's scores alone" do
      deck = create(:language_card).deck
      sense = deck.word_list.senses.sole
      create(:skill_score, sense:, user: create(:user))

      expect { described_class.call(deck) }.not_to change(SkillScore, :count)
    end

    it "leaves the owner's scores on other senses alone" do
      deck = create(:reading_deck)
      create(:skill_score)

      expect { described_class.call(deck) }.not_to change(SkillScore, :count)
    end

    it "sends the words back to new in the owner's other decks" do
      deck = create(:language_card, :done).deck
      other = create(:reading_deck)
      share_senses(deck, other)

      described_class.call(deck)

      expect(other.new_count).to eq(1)
    end
  end
end
