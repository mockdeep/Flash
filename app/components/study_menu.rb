# frozen_string_literal: true

module Components
  # One of the study page's settings: a button showing what is picked,
  # opening a menu of the choices the block renders.
  class StudyMenu < Components::Base
    def initialize(label:, letter:, modifier:)
      super()
      @label = label
      @letter = letter
      @modifier = modifier
    end

    def view_template(&)
      div(class: "study-menu", data: disclosure_data) do
        render_toggle
        div(class: "study-menu__panel", hidden: true, **panel_attributes) do
          p(class: "study-menu__label") { @label }
          yield
        end
      end
    end

    private

    def panel_attributes
      { role: "menu", data: { disclosure_target: "panel" } }
    end

    def disclosure_data
      {
        controller: "disclosure",
        action:
          "click@window->disclosure#handleDocClick " \
          "keydown@window->disclosure#handleEsc",
      }
    end

    def render_toggle
      button(
        type: "button",
        class: "study-menu__toggle study-menu__toggle--#{@modifier}",
        aria: { label: @label, expanded: "false", haspopup: "menu" },
        data: {
          disclosure_target: "toggle",
          action: "click->disclosure#toggle",
        },
      ) { span(class: "study-menu__letter") { @letter } }
    end
  end
end
