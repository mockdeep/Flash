# frozen_string_literal: true

module Components
  class FuzzyFindAnswers < Components::Base
    INPUT_ID = "fuzzy-find-input"
    FORM_ID = "fuzzy-find-form"
    NO_AUTO = {
      autocomplete: "off",
      autocapitalize: "off",
      autocorrect: "off",
      spellcheck: "false",
    }.freeze
    # The fields the script fills in as an answer is picked.
    ANSWER_TARGETS = {
      "answer[answer]" => "answerInput",
      "answer[possible_answers][]" => "possibleAnswerInput",
      "answer[typed]" => "typedInput",
    }.freeze

    attr_accessor :deck, :card, :answers, :fields

    # The fields are extra hidden fields to send with the answer, by name.
    def initialize(deck:, card:, answers:, fields:)
      super()
      self.deck = deck
      self.card = card
      self.answers = answers
      self.fields = fields
    end

    def view_template
      div(class: "fuzzy-find", data: root_data) do
        render_form
        label(for: INPUT_ID, class: "form-label") { "Your answer" }
        render_input
        render_results_container
        render_no_matches
        render(UnknownAnswerButton.new(form: FORM_ID))
        render_match_template
      end
    end

    private

    def root_data
      {
        controller: "fuzzy-find",
        fuzzy_find_answers_value: answers.to_json,
      }
    end

    def render_input
      input(**input_attrs)
    end

    def input_attrs
      {
        type: "text",
        id: INPUT_ID,
        class: "form-input fuzzy-find__input",
        autofocus: true,
        data: input_data,
        **NO_AUTO,
      }
    end

    def input_data
      {
        fuzzy_find_target: "input",
        action:
          "input->fuzzy-find#filter " \
          "keydown.down->fuzzy-find#moveDown " \
          "keydown.up->fuzzy-find#moveUp " \
          "keydown.enter->fuzzy-find#submitSelected",
      }
    end

    def render_form
      form_with(
        url: deck_study_path(deck),
        method: :patch,
        id: FORM_ID,
        data: { fuzzy_find_target: "form", turbo_frame: "study" },
      ) do |form|
        render_form_fields(form)
      end
    end

    def render_form_fields(form)
      form.hidden_field("answer[card_id]", value: card.id)
      fields.each { |name, value| form.hidden_field(name, value:) }
      ANSWER_TARGETS.each do |name, target|
        form.hidden_field(name, data: { fuzzy_find_target: target })
      end
    end

    def render_results_container
      ol(class: "study-answers-grid", data: { fuzzy_find_target: "results" })
    end

    def render_no_matches
      p(
        class: "fuzzy-find__no-matches",
        data: { fuzzy_find_target: "noMatches" },
        hidden: true,
      ) { "No matches" }
    end

    def render_match_template
      template(data: { fuzzy_find_target: "matchTemplate" }) do
        li do
          button(
            type: "button",
            class: "answer-button",
            data: { action: "fuzzy-find#select" },
          ) { span(class: "answer-text") }
        end
      end
    end
  end
end
