# frozen_string_literal: true

module Components
  class GuideReading < Components::Base
    TEXT_CLASSES = ["reading-snippets", "reading-snippets--readings"].freeze

    def view_template
      section(id: "reading", class: "guide__section") do
        h2 { "The Read tab: words in real texts" }
        render_intro
        render(GuideExample.new(caption: "Words on the Read tab")) { sample }
        render_notes
      end
    end

    private

    def render_intro
      p do
        <<~TEXT
          Some language decks are built from real texts, like stories or
          articles. Their study page has a Read tab that shows the text, with
          each word marked by how well you know it.
        TEXT
      end
    end

    def sample
      div(class: TEXT_CLASSES) do
        div(class: "reading-snippet") do
          p do
            word("我", "wǒ", "done")
            word("喜欢", "xǐhuan")
            word("红", "hóng", "missed")
            word("花", "huā", "new")
          end
        end
      end
    end

    def word(text, reading, state = nil)
      classes = ["reading-snippet__word"]
      classes << "reading-snippet__word--#{state}" if state
      span(class: classes) do
        ruby do
          plain(text)
          rt { reading }
        end
      end
    end

    def render_notes
      ul do
        li { "Green words are finished" }
        li { "Grey words are ones you haven't studied yet" }
        li { "Dark words are ones you're still learning" }
        li { "A word shows its reading above it until you get it right" }
        lookup_note
        star_note
        pages_note
      end
    end

    def lookup_note
      li do
        <<~TEXT
          Tap a word to see what it means. If it's a green word you've
          forgotten, press Restudy to bring it back when you study.
        TEXT
      end
    end

    def star_note
      li do
        <<~TEXT
          A word's popover, like its card after you answer, lets you star it
          to look into later, or flag it if its meaning or reading looks
          wrong. Your starred and flagged words each have a page, linked from
          the language's map and its row on your decks page.
        TEXT
      end
    end

    def pages_note
      li do
        <<~TEXT
          Turn the page with Back and Next, or the arrow keys. Flash remembers
          the page you were on.
        TEXT
      end
    end
  end
end
