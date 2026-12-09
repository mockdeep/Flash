# frozen_string_literal: true

module Components
  class CardFront < Components::Base
    def initialize(text:, deck:, id: nil, reading: nil, card: nil)
      super()
      @text = text
      @deck = deck
      @id = id
      @reading = reading
      @card = card
    end

    def view_template(&)
      div(class: "card-front-wrapper", data: wrapper_data) do
        h2(class: "card-front", id: @id) { @text }
        render_example_word
        render_reading
        render(Components::CardMenu.new(deck: @deck))
        yield if block_given?
      end
    end

    private

    def wrapper_data
      data = {
        controller: "disclosure",
        action:
          "click@window->disclosure#handleDocClick " \
          "keydown@window->disclosure#handleEsc",
      }
      return data if @card.nil?

      data.merge(font_target: "card", card_id: @card.id)
    end

    # Which of a kanji's readings the card asks for: the word it is read in.
    def render_example_word
      example_word = @card&.example_word
      return if example_word.blank?

      div(class: "card-front__example-word", lang: "ja") { example_word }
    end

    def render_reading
      return if @reading.nil?

      render(Components::CardReading.new(reading: @reading))
    end
  end
end
