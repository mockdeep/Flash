# frozen_string_literal: true

RSpec.describe CardSenses do
  def curriculum_card(**)
    word_list = create(:word_list, curriculum: true)
    create(:language_card, deck: create(:reading_deck, word_list:), **)
  end

  describe ".senses" do
    it "returns the senses a list's cards hold" do
      deck = create(:reading_deck)
      card = create(:language_card, deck:, back: "flower; to spend")

      senses = described_class.senses(deck.word_list_id)

      expect(senses.ids).to match_array(card.sense_ids)
    end

    it "leaves out another list's senses" do
      deck = create(:reading_deck)
      create(:language_card)

      expect(described_class.senses(deck.word_list_id)).to be_empty
    end

    it "adds a word's sense a curriculum list holds" do
      card = create(:language_card, back: "to spend")
      common = curriculum_sense(card, "flower")

      expect(described_class.senses(card.deck.word_list_id)).to include(common)
    end

    it "leaves out a word's sense no curriculum list holds" do
      card = create(:language_card, back: "to spend")
      create(:sense, entry: Sense.find(card.sense_ids.first).entry)

      expect(described_class.senses(card.deck.word_list_id).count).to eq(1)
    end

    it "lists a sense the list holds once, though a curriculum list does too" do
      curriculum_card(front: "花", back: "flower")
      card = create(:language_card, front: "花", back: "flower")

      expect(described_class.senses(card.deck.word_list_id).count).to eq(1)
    end
  end
end
