# frozen_string_literal: true

module Components
  # One word on the Read tab: a button opening its popover, with its reading
  # over it where the language has readings: in its own script, over each
  # run of kanji, where it has script readings (Japanese furigana). Clicking
  # it records a view of a new word and tells the popover's flag which word
  # it is. A skipped word has no card, so it has no state and records
  # nothing.
  class ReadingWord < Components::Base
    CLASS = "reading-snippet__word"

    attr_accessor :text, :lookup, :piece, :language

    delegate :sense, :state, to: :lookup

    # The lookup is the word's popover, which knows its sense and state.
    def initialize(text:, lookup:, piece:, language:)
      super()
      self.text = text
      self.lookup = lookup
      self.piece = piece
      self.language = language
    end

    def view_template
      button(type: "button", popovertarget: lookup.id, **attributes) do
        ruby { render_readings }
      end
    end

    private

    def render_readings
      return render_furigana if language.script_readings

      plain(text)
      rt { sense.entry.reading } if language.readings
    end

    def render_furigana
      Furigana.pairs(text, sense.entry.script_reading).each do |base, over|
        plain(base)
        rt { over }
      end
    end

    def attributes
      return { class: CLASS } unless sense

      { class: [CLASS, ("#{CLASS}--#{state}" if state)], data: }
    end

    def data
      sense_id = sense.id
      {
        sense_id:,
        action: "miss#view flag#place",
        miss_sense_id_param: sense_id,
        flag_lookup_param: lookup.id,
        flag_sentence_param: piece.sentence_id,
        flag_token_param: piece.index,
      }
    end
  end
end
