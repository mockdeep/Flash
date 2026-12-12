# frozen_string_literal: true

RSpec.describe CardSenses do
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
  end
end
