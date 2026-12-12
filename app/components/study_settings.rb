# frozen_string_literal: true

module Components
  # The study page's settings, beside the Study | Read tabs so they serve
  # both: text size, and on Mandarin decks the font and characters, each its
  # own menu.
  class StudySettings < Components::Base
    SIZES = {
      "s" => "Small",
      "m" => "Medium",
      "l" => "Large",
      "xl" => "Extra large",
    }.freeze

    FONTS = {
      "hei" => "Hei",
      "song" => "Song",
      "kai" => "Kai",
      "hand" => "Calligraphy",
      "semantic" => "Semantic",
      "random" => "Random",
    }.freeze

    def initialize(deck:)
      super()
      @deck = deck
    end

    def view_template
      div(class: "study-settings") do
        render_size_menu
        render_hanzi_menus if @deck.mandarin?
      end
    end

    private

    def render_size_menu
      menu = StudyMenu.new(label: "Text size", letter: "AA", modifier: "size")
      render(menu) do
        SIZES.each { |code, label| render_size_option(code, label) }
      end
    end

    def render_hanzi_menus
      render(StudyMenu.new(label: "Font", letter: "汉", modifier: "font")) do
        FONTS.each { |code, label| render_font_option(code, label) }
      end
      render(script_menu) { render(ScriptOptions.new(deck: @deck)) }
    end

    def script_menu
      letter = ScriptOptions::SCRIPTS[@deck.script].first
      StudyMenu.new(label: "Characters", letter:, modifier: "script")
    end

    def render_size_option(code, label)
      render_option(label, letter: "A", data: size_option_data(code))
    end

    def render_font_option(code, label)
      render_option(label, letter: "汉", data: font_option_data(code))
    end

    def render_option(label, letter:, data:)
      button(
        type: "button",
        class: "study-menu__option",
        role: "menuitemradio",
        aria: { checked: "false" },
        data:,
      ) do
        span(class: "study-menu__option-letter") { letter }
        span(class: "study-menu__option-label") { label }
      end
    end

    def size_option_data(code)
      {
        text_size_target: "option",
        size: code,
        action: "click->text-size#setSize click->disclosure#close",
      }
    end

    def font_option_data(code)
      {
        font_target: "option",
        font: code,
        action: "click->font#setFont click->disclosure#close",
      }
    end
  end
end
