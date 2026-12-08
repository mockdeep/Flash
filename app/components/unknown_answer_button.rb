# frozen_string_literal: true

module Components
  # Sends a typed-answer form with no answer picked, which counts as a miss.
  class UnknownAnswerButton < Components::Base
    def initialize(form:)
      super()
      @form = form
    end

    def view_template
      button(
        type: "submit",
        form: @form,
        class: "#{button_class(:ghost)} hotkey-button fuzzy-find__unknown",
        data: { hotkeys_target: "click", hotkey: "Escape" },
      ) do
        span { "I don't know" }
        span(class: "hotkey-hint") { "[esc]" }
      end
    end
  end
end
