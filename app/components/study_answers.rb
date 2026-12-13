# frozen_string_literal: true

module Components
  class StudyAnswers < Components::Base
    attr_accessor :deck, :study

    def initialize(deck:, study:)
      super()
      self.deck = deck
      self.study = study
    end

    def view_template
      case study.presentation_mode
      when :intro then render_intro
      when :fuzzy_find then render(fuzzy_find_answers)
      when :fuzzy_reading then render_fuzzy_reading
      when :reading then render_reading
      else render_answers
      end
    end

    private

    def card = study.next_card

    def practice = (true if study.practice?)

    def answers
      @answers ||= study.possible_answers
    end

    def readings
      @readings ||= study.option_readings
    end

    def hint(text)
      p(class: "keyboard-hint") { text }
    end

    def fuzzy_find_answers(stage: nil)
      fields = { "answer[stage]" => stage, "practice" => practice }.compact
      FuzzyFindAnswers.new(deck:, card:, answers:, fields:)
    end

    def render_answers(stage: nil)
      ol(class: "study-answers-grid") do
        answers.each_with_index do |answer, index|
          li { render_answer(answer, index + 1, stage:) }
        end
      end
      hint("Press 1-5 to answer")
    end

    def render_fuzzy_reading
      hint("Type the reading")
      render(fuzzy_find_answers(stage: "reading"))
    end

    def render_reading
      hint("Pick the reading")
      render_answers(stage: "reading")
    end

    def render_intro
      hint("New word")
      ol(class: "study-answers-grid") do
        li { render_answer(answers.first, 1, stage: "intro") }
      end
      hint("Press 1 to continue")
    end

    def render_answer(answer, number, stage:)
      button_to(
        deck_study_path(deck),
        data: { hotkeys_target: "click", hotkey: number.to_s },
        params: answer_params(answer, stage),
        method: :patch,
        class: "answer-button",
      ) do
        span(class: "answer-number") { number.to_s }
        render_text(answer)
      end
    end

    def render_text(answer)
      reading = readings[answer]
      span(class: "answer-reading") { "(#{reading})" } if reading.present?
      span(class: "answer-text") { answer }
    end

    def answer_params(answer, stage)
      fields = { answer:, card_id: card.id, possible_answers: answers, stage: }
      { answer: fields.compact, practice: }.compact
    end
  end
end
