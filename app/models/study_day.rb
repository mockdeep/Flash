# frozen_string_literal: true

# What a deck studied in the current batch on one day in its owner's time
# zone: every card studied, or with a target or all-due-cards goal its right
# answers (`Deck#counts_attempts?`). A deck with a target date saves the
# day's goal here when the row is made. Recalculating works the goal out again
# and starts a new batch, counting again from zero. Keeping going also starts
# a new batch, but one sized to lower tomorrow's goal by one step.
class StudyDay < ApplicationRecord
  belongs_to :deck

  validates :deck_id, presence: true
  validates :studied_on, presence: true
  validates :completed_count, presence: true

  def self.today
    find_or_create_by!(studied_on: Date.current) do |study_day|
      study_day.goal = study_day.deck.target_goal
    end
  end

  # Mirrored by Deck::GOAL_UNMET. A target finished today keeps the goal it
  # opened the day with; a target day after that has none. An all-due-cards
  # goal is what's done plus the cards left today.
  def study_goal
    return completed_count + deck.due_count if deck.due_mode?

    (goal if deck.target_mode?) || deck.study_goal
  end

  def record_completion! = increment!(:completed_count)

  def recalculate! = update!(goal: deck.target_goal, completed_count: 0)

  def keep_going!
    update!(goal: deck.cards_to_lower_goal, completed_count: 0)
  end
end
