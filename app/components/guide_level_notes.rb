# frozen_string_literal: true

module Components
  # The notes under the guide's level examples.
  class GuideLevelNotes < Components::Base
    def view_template
      ul do
        order_note
        new_word_note
        waiting_note
        typing_note
        readings_note
        bar_note
      end
    end

    private

    def order_note
      li do
        <<~TEXT
          Each day starts with the cards closest to finished: level 4 first,
          then level 3, and so on down to level 1 and new cards. In a deck
          made from a text, cards come in the order the text uses their words.
        TEXT
      end
    end

    def new_word_note
      li do
        <<~TEXT
          The first time a new word comes up, Flash shows it with its answer,
          so you never have to guess at a word you haven't seen. Press 1 to
          move on, and it will be asked a little later. You'll have at most
          five new words in play at once.
        TEXT
      end
    end

    def waiting_note
      li do
        <<~TEXT
          When every card left to finish is waiting, Flash tells you when the
          next one is due. Press Keep Practicing to go over the waiting cards
          anyway. A right answer in practice doesn't move a card up, and a
          wrong one still sends it back to level 1.
        TEXT
      end
    end

    def typing_note
      li do
        <<~TEXT
          Multiple choice gets you started. Typing the answer shows you really
          remember it, not just recognize it. As you type, Flash lists the
          answers that start with what you've typed, and you pick one. Tone
          marks can be left out, so "hua" finds both huā and huà. If you
          can't remember, press "I don't know" to see the answer.
        TEXT
      end
    end

    def readings_note
      li do
        <<~TEXT
          Readings, like pinyin, are only asked for on cards that have
          them. Other cards skip straight to the meaning. At level 1, each
          answer shows its reading, so you start learning it before you're
          asked for it.
        TEXT
      end
    end

    def bar_note
      li do
        <<~TEXT
          The bar at the top of the study page shows how many of the deck's
          cards are finished and how many sit at each level.
        TEXT
      end
    end
  end
end
