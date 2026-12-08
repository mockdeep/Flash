# frozen_string_literal: true

module Components
  class GuideLevels < Components::Base
    # One card, the guide's flower, as each level asks it.
    EXAMPLES = {
      "Level 1: pick the meaning" => {
        hint: "Press 1-5 to answer",
        choices: ["tree", "flower", "grass", "to eat", "red"],
        readings: {
          "tree" => "shù",
          "flower" => "huā",
          "grass" => "cǎo",
          "to eat" => "chī",
          "red" => "hóng",
        },
      },
      "Level 2: pick the reading, then the meaning" => {
        hint: "Pick the reading",
        choices: ["huà", "hǎo", "huā", "huǒ", "hē"],
      },
      "Level 3: pick the reading, then type the meaning" => {
        hint: "Type the meaning",
        typed: "flo",
        choices: ["flower", "floor"],
      },
      "Level 4: type the reading, then the meaning" => {
        hint: "Type the reading",
        typed: "hua",
        choices: ["huā", "huà"],
      },
    }.freeze

    def view_template
      section(id: "levels", class: "guide__section") do
        h2 { "Levels: from recognizing to remembering" }
        render_intro
        render_examples
        render(GuideLevelNotes.new)
      end
    end

    private

    def render_intro
      p do
        <<~TEXT
          Each card climbs four levels, and is finished once you've answered
          it right at level 4. A wrong answer sends it back to level 1. A right
          answer moves it up and makes it wait before it comes back: a day
          after level 1, three after level 2 and a week after level 3.
        TEXT
      end
      p { "Here's one card, 花 (flower), as it changes from level to level." }
    end

    def render_examples
      div(class: "guide__examples") do
        EXAMPLES.each { |caption, card| example(caption, **card) }
      end
    end

    def example(caption, **)
      render(GuideExample.new(caption:)) do
        render(GuideCard.new(front: "花", **))
      end
    end
  end
end
