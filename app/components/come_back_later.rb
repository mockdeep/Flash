# frozen_string_literal: true

module Components
  # Shown when every card left to finish is waiting after a right answer.
  class ComeBackLater < Components::Base
    def initialize(deck:, demo:)
      super()
      @deck = deck
      @demo = demo
    end

    def view_template
      div(class: "accent-box") do
        div(class: "accent-box__icon") { "🌙" }
        div(class: "accent-box__content") { render_message }
      end
      div(class: "session-milestone-actions") { render_actions }
    end

    private

    def render_message
      h2(class: "accent-box__heading") { "That's all for now" }
      p(class: "accent-box__text") do
        <<~TEXT
          After a right answer, a card waits before it comes back. It's a
          day after level 1, three days after level 2 and a week after
          level 3. Every card left to finish is waiting.
        TEXT
      end
      p(class: "accent-box__text") { "Next card due #{due_day}." }
    end

    def due_day
      due_on = @deck.next_due_on
      return "tomorrow" if due_on == Date.tomorrow

      due_on.strftime("%A, %B %-d")
    end

    def render_actions
      if @demo
        link_to("Sign Up Free", new_account_path, **link_options(:primary))
        keep_practicing_link
      else
        next_deck_link
        keep_practicing_link
        link_to("All Decks", decks_path, **link_options(:secondary))
      end
    end

    def next_deck_link
      next_deck = @deck.user.next_unmet_deck(after: @deck)
      render(Components::NextDeckLink.new(deck: next_deck)) if next_deck
    end

    def link_options(kind)
      { class: "session-milestone-#{kind}", data: { turbo_frame: "_top" } }
    end

    def keep_practicing_link
      link_to(
        deck_study_path(@deck, practice: true),
        class: "hotkey-button session-milestone-secondary",
        data: { hotkeys_target: "click", hotkey: "k" },
      ) do
        span { "Keep Practicing" }
        span(class: "hotkey-hint") { "[k]" }
      end
    end
  end
end
