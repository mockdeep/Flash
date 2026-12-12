# frozen_string_literal: true

module Components
  # The choices in a Mandarin deck's Characters menu. The script is the
  # deck's, so picking one saves it and reloads the page, Read tab and all.
  class ScriptOptions < Components::Base
    SCRIPTS = {
      "simplified" => ["简", "Simplified"],
      "traditional" => ["繁", "Traditional"],
    }.freeze

    def initialize(deck:)
      super()
      @deck = deck
    end

    def view_template
      SCRIPTS.each do |script, (letter, label)|
        render_option(script, letter, label)
      end
    end

    private

    def render_option(script, letter, label)
      button_to(deck_script_path(@deck), **option_attributes(script)) do
        span(class: "study-menu__option-letter") { letter }
        span(class: "study-menu__option-label") { label }
      end
    end

    def option_attributes(script)
      {
        method: :patch,
        params: { script: },
        class: "study-menu__option",
        role: "menuitemradio",
        aria: { checked: (@deck.script == script).to_s },
        form: { data: { turbo_frame: "_top" } },
      }
    end
  end
end
