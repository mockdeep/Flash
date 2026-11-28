# frozen_string_literal: true

module Components
  # A sentence from a text as written, the tokens of one sense marked, over
  # the title of the text it comes from.
  class ExampleSentence < Components::Base
    def initialize(sentence:, sense:)
      super()
      @sentence = sentence
      @sense = sense
    end

    def view_template
      q { pieces.each { render_piece(it) } }
      cite { @sentence.source.title }
    end

    private

    def pieces
      sentence = @sentence
      Snippet::Paragraph.new(text: sentence.body, sentences: [sentence]).pieces
    end

    def render_piece(piece)
      text = piece.text
      piece.token["sense_id"] == @sense.id ? mark { text } : plain(text)
    end
  end
end
