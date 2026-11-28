# frozen_string_literal: true

class DeckCompletionsController < ApplicationController
  def create
    deck = current_user.decks.find(params.expect(:deck_id))
    raise ActiveRecord::RecordNotFound unless deck.completable?

    Decks::Complete.call(deck)
    flash[:success] = t(".success")
    redirect_to(deck_path(deck))
  end
end
