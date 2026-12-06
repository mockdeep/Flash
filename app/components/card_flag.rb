# frozen_string_literal: true

module Components
  # The answered card's flag, beside its star: a popover to send a note
  # saying what looks wrong with the word, or once sent, the note and a way
  # to take it back. Sending or withdrawing swaps it by Turbo Stream. The
  # answers the card showed (`Flag#answers`) go with the note, and come back
  # with the swap, so a withdrawn flag's form still has them.
  class CardFlag < Components::Base
    ID = "card-flag"

    attr_accessor :deck, :card, :flag, :answers

    def initialize(deck:, card:, flag:, answers: {})
      super()
      self.deck = deck
      self.card = card
      self.flag = flag
      self.answers = answers
    end

    def view_template
      div(id: ID, class: "card-flag") do
        render_button
        div(id: "#{ID}-popover", popover: true, class: "flag-popover") do
          flag ? render_flagged : render_form
        end
      end
    end

    private

    def render_button
      button(
        type: "button",
        class: "card-flag__button",
        popovertarget: "#{ID}-popover",
        aria: { label:, pressed: flag.present?.to_s },
      ) { flag ? "⚑" : "⚐" }
    end

    def label = "#{flag ? "Flagged" : "Flag"} #{card.headword}"

    def render_form
      url = deck_flags_path(deck)
      fields = { card_id: card.id, answers: }
      render(FlagForm.new(id: "#{ID}-form", url:, fields:))
    end

    def render_flagged
      p(class: "flag-popover__title") { "You flagged this word" }
      p(class: "flag-popover__note") { flag.note }
      button_to(
        "Withdraw",
        flag_path(flag),
        method: :delete,
        params: { deck_id: deck.id, card_id: card.id, answers: },
        class: button_class(:compact),
        form: { data: { turbo: true } },
      )
    end
  end
end
