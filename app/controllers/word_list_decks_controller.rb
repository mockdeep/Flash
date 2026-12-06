# frozen_string_literal: true

# Starts a list from the reading map: finds or makes the user's deck over it
# and opens its study page. A visitor starts the demo as a new guest.
class WordListDecksController < ApplicationController
  include DemoSession

  skip_before_action(:authenticate_user)

  def create
    lists = WordList.visible_to(current_user)
    word_list = lists.find(params.expect(:word_list_id))

    redirect_to(deck_study_path(deck_over(word_list)))
  end

  private

  def deck_over(word_list)
    return current_user.reading_deck_over(word_list) if current_user.logged_in?

    result = Demo::CreateGuestUser.call(
      word_list:,
      time_zone: params[:time_zone],
    )
    save_demo_session(result)
    result.deck
  end
end
