# frozen_string_literal: true

class MilestonesController < ApplicationController
  skip_before_action(:authenticate_user)
  before_action(:authenticate_guest)

  def update
    deck = current_user.decks.find(params.expect(:deck_id))
    if deck.update(milestone_params)
      recalculate(deck)
    else
      flash[:error] = deck.errors.full_messages.to_sentence
    end
    redirect_to(deck_study_path(deck))
  end

  private

  def milestone_params
    params.expect(
      deck: [:goal_mode, :study_goal, :target_date, :target_snippet_id],
    )
  end

  def recalculate(deck)
    return unless recalculate?(deck)

    deck.study_days.today.recalculate!
  end

  def recalculate?(deck)
    params[:recalculate].present? ||
      deck.saved_change_to_goal_mode? ||
      deck.saved_change_to_target_date? ||
      deck.saved_change_to_target_snippet_id?
  end
end
