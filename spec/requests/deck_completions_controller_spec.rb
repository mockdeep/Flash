# frozen_string_literal: true

RSpec.describe DeckCompletionsController do
  describe "#create" do
    it "finishes every card in the deck" do
      login_as(default_user)
      deck = create(:deck)
      card = create(:basic_card, deck:)

      expect { post(deck_completion_path(deck)) }
        .to change_record(card, :correct_streak).to(Deck::LEVELS)
    end

    it "goes back to the deck" do
      login_as(default_user)
      deck = create(:deck)

      post(deck_completion_path(deck))

      expect(response).to redirect_to(deck_path(deck))
    end

    it "says the cards are finished" do
      login_as(default_user)
      deck = create(:deck)

      post(deck_completion_path(deck))

      expect(flash[:success]).to eq("Every card marked finished")
    end

    it "is not found for a music deck" do
      login_as(default_user)
      deck = create(:music_deck)

      post(deck_completion_path(deck))

      expect(response).to have_http_status(:not_found)
    end

    it "is not found for another user's deck" do
      login_as(default_user)
      deck = create(:deck, user: create(:user))

      post(deck_completion_path(deck))

      expect(response).to have_http_status(:not_found)
    end
  end
end
