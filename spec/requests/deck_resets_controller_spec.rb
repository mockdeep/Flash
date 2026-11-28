# frozen_string_literal: true

RSpec.describe DeckResetsController do
  describe "#create" do
    it "sends every card in the deck back to new" do
      login_as(default_user)
      deck = create(:deck)
      card = create(:basic_card, :done, deck:)

      expect { post(deck_reset_path(deck)) }
        .to change_record(card, :correct_streak).to(0)
    end

    it "goes back to the deck" do
      login_as(default_user)
      deck = create(:deck)

      post(deck_reset_path(deck))

      expect(response).to redirect_to(deck_path(deck))
    end

    it "says the cards are back to new" do
      login_as(default_user)
      deck = create(:deck)

      post(deck_reset_path(deck))

      expect(flash[:success]).to eq("Every card is back to new")
    end

    it "is not found for another user's deck" do
      login_as(default_user)
      deck = create(:deck, user: create(:user))

      post(deck_reset_path(deck))

      expect(response).to have_http_status(:not_found)
    end
  end
end
