# frozen_string_literal: true

class DeckResetsController < ApplicationController
  def create
    deck = current_user.decks.find(params.expect(:deck_id))
    Decks::Reset.call(deck)
    flash[:success] = t(".success")
    redirect_to(deck_path(deck))
  end
end
