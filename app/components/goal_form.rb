# frozen_string_literal: true

module Components
  # One of the study-goal dialog's forms: no goal ("none"), a hand-set daily
  # goal ("session"), a target date ("target"), or every card due today
  # ("due"). Each is a whole form with
  # its own goal_mode, so the dialog can show one and hide the rest with CSS
  # alone.
  class GoalForm < Components::Base
    HINTS = {
      "none" => <<~TEXT,
        Study as much as you like. The study page counts the cards you study
        today, right or wrong.
      TEXT
      "session" => <<~TEXT,
        Study the same number of cards each day. The study page shows how
        close you are.
      TEXT
      "target" => <<~TEXT,
        Pick a date to finish the deck by, or for a text, a chapter to get
        up to. Each day's goal is worked out for you.
      TEXT
      "due" => <<~TEXT,
        Study every card that's ready today, new ones included. Best for
        small decks, or ones that are nearly finished.
      TEXT
    }.freeze

    def initialize(deck:, mode:, study_goal:)
      super()
      @deck = deck
      @mode = mode
      @study_goal = study_goal
    end

    def view_template
      form_with(**form_options) do |form|
        form.hidden_field(:goal_mode, value: @mode)
        p(class: "edit-card__goal-hint") { HINTS[@mode] }
        render_fields(form)
        render_actions(form)
      end
    end

    private

    # The namespace keeps field ids unique across the dialog's forms.
    def form_options
      {
        model: @deck,
        url: deck_milestone_path(@deck),
        method: :patch,
        namespace: @mode,
        class: "edit-card__goal-form edit-card__goal-form--#{@mode}",
      }
    end

    # The no-goal and all-due-cards forms have no fields, only their
    # goal_mode.
    def render_fields(form)
      case @mode
      when "target" then fields { render(target_fields(form)) }
      when "session" then fields { study_goal_field(form) }
      end
    end

    def fields(&) = div(class: "edit-card__fields", &)

    def target_fields(form)
      Components::TargetGoalFields.new(
        form:, deck: @deck, study_goal: @study_goal,
      )
    end

    def study_goal_field(form)
      div(class: "form-field") do
        form.label(:study_goal, "Cards per session", class: "form-label")
        form.number_field(
          :study_goal,
          min: 1,
          max: @deck.cards_count,
          required: true,
          class: "form-input",
        )
      end
    end

    def render_actions(form)
      div(class: "edit-card__actions") do
        button(
          type: "button",
          class: button_class(:ghost, :compact),
          data: { action: "click->dialog#close" },
        ) { "Cancel" }
        form.submit("Save", class: button_class(:primary, :compact))
      end
    end
  end
end
