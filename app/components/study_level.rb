# frozen_string_literal: true

module Components
  # The level a card is asked at, above it on the question and the answer
  # alike, and on a deck over a text how far into it study has reached.
  class StudyLevel < Components::Base
    attr_accessor :deck, :level

    def initialize(deck:, level:)
      super()
      self.deck = deck
      self.level = level
    end

    # Before any word is seen, study is at the text's first page.
    def view_template
      data = {
        tab_nudge_target: "studyPage",
        page: place || 1,
        unseen: study_place.unseen?,
      }
      p(class: "study-level", data:) { text }
    end

    private

    def text
      label = "Level #{level}"
      place ? "#{label} · Studying up to page #{place}" : label
    end

    def study_place = @study_place ||= StudyPlace.new(deck)

    def place = study_place.page
  end
end
