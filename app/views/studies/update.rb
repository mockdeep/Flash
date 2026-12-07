# frozen_string_literal: true

module Views
  module Studies
    class Update < Views::Base
      include StudyPageData

      attr_accessor :deck, :result, :completed, :study_goal, :demo

      def initialize(deck:, result:, completed:, study_goal:, demo: false)
        super()
        self.deck = deck
        self.result = result
        self.completed = completed
        self.study_goal = study_goal
        self.demo = demo
      end

      def view_template
        div(class: "content-container study-page", data: study_page_data) do
          turbo_frame_tag("study", class: "study-frame") do
            render(
              Components::SessionProgress.new(deck:, completed:, study_goal:),
            )
            render(Components::PracticeLabel.new) if result.practice?
            render(Components::StudyLevel.new(deck:, level: result.level))

            render_card_result
            unless deck.flat_cards?
              render(Components::WordStates.new(deck:, card: result.card))
            end
          end
          render_text_size_hotkeys
        end
      end

      private

      def render_card_result
        controller_data = demo ? {} : { controller: "dialog" }
        card = result.card

        div(data: controller_data) do
          div(class: "edit-card__front-wrapper") do
            args = {
              text: result.question,
              id: "card-question",
              deck:,
              reading: card.reading.to_s,
              card_id: card.id,
            }
            render(Components::CardFront.new(**args)) { render_word_marks }
            if editable?
              button(
                type: "button",
                class: "edit-card__trigger",
                aria: { label: "Edit card" },
                data: {
                  action: "click->dialog#open",
                  hotkeys_target: "click",
                  hotkey: "e",
                },
              ) { "✏" }
            end
            render(Components::StudyExample.new(card:))
          end

          ol(class: "study-answers-grid") do
            result.possible_answers.each { |answer| render_answer_row(answer) }
          end

          if editable?
            dialog(
              class: "dialog",
              data: {
                dialog_target: "dialog",
                action: "click->dialog#closeOnBackdropClick",
              },
            ) do
              div(class: "dialog__header") do
                h2(class: "dialog__title") { "Edit Card" }
                button(
                  type: "button",
                  class: "dialog__close",
                  data: { action: "click->dialog#close" },
                ) { "✕" }
              end
              div(class: "dialog__body") do
                render(Views::Cards::EditForm.new(deck:, card: result.card))
              end
            end
          end

          data = { hotkeys_target: "click", hotkey: " " }
          link_to(
            next_card_path,
            data:,
            class: "hotkey-button next-card-button",
          ) do
            span { "Next Card" }
            span(class: "hotkey-hint") { "[space]" }
          end
        end
      end

      # Stars are for looking into a word and flags for reporting one that
      # looks wrong, so only language decks have them.
      def render_word_marks
        return if demo || deck.flat_cards?

        render_star
        render_flag
      end

      def render_star
        language = deck.language
        headword = result.card.headword
        star = deck.user.stars.find_by(language:, headword:)
        render(Components::StarButton.new(language:, headword:, star:))
      end

      def render_flag
        card = result.card
        flag = Flag.open_for_card(deck.user, card)
        render(Components::CardFlag.new(deck:, card:, flag:, answers:))
      end

      # What the card showed, for a flag to keep.
      def answers
        {
          options: result.possible_answers,
          correct: result.correct_answer,
          chosen: result.selected_answer,
          typed: result.typed,
        }.compact_blank
      end

      def next_card_path
        practice = (true if result.practice?)
        deck_study_path(deck, exclude: result.card.id, practice:)
      end

      # Card editing is a flat-card affair: language cards read their content
      # from the shared compendium, so there is nothing card-local to edit.
      def editable? = !demo && deck.flat_cards?

      def show_streak_pips?(answer)
        answer == result.correct_answer && result.correct?
      end

      def render_answer_row(answer)
        correct = answer == result.correct_answer
        li do
          div(class: "answer-row #{answer_row_class(answer)}") do
            span(class: "answer-number") { answer_badge(answer) }
            answer_id = ("correct-answer-text" if correct)
            span(class: "answer-text", id: answer_id) { answer }
            render_gloss if correct
            render_streak_pips if show_streak_pips?(answer)
          end
        end
      end

      def render_gloss
        gloss = result.gloss
        span(class: "answer-gloss") { gloss } if gloss.present?
      end

      # How far the word now is toward finished.
      def render_streak_pips
        levels = Deck::LEVELS
        filled = [result.card.correct_streak, levels].min
        span(class: "answer-streak") do
          span(class: "answer-streak__pips", aria: { hidden: "true" }) do
            levels.times do |i|
              span(class: ["streak-pip", ("streak-pip--filled" if i < filled)])
            end
          end
          span(class: "answer-streak__count") { "#{filled}/#{levels}" }
        end
      end

      def answer_row_class(answer)
        if answer == result.correct_answer
          "answer-correct"
        elsif answer == result.selected_answer
          "answer-incorrect"
        else
          "answer-faded"
        end
      end

      def answer_badge(answer)
        if answer == result.correct_answer
          "✓"
        elsif answer == result.selected_answer
          "✗"
        else
          ""
        end
      end
    end
  end
end
