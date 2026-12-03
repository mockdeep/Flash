# frozen_string_literal: true

module Components
  # The answered card's flag, beside its star: a popover to send a note
  # saying what looks wrong with the word, or once sent, the note and a way
  # to take it back. Sending or withdrawing swaps it by Turbo Stream.
  class CardFlag < Components::Base
    ID = "card-flag"

    attr_accessor :deck, :card, :flag

    def initialize(deck:, card:, flag:)
      super()
      self.deck = deck
      self.card = card
      self.flag = flag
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
      render(FlagForm.new(id: "#{ID}-form", url:, fields: { card_id: card.id }))
    end

    def render_flagged
      p(class: "flag-popover__title") { "You flagged this word" }
      p(class: "flag-popover__note") { flag.note }
      button_to(
        "Withdraw",
        flag_path(flag),
        method: :delete,
        params: { deck_id: deck.id, card_id: card.id },
        class: button_class(:compact),
        form: { data: { turbo: true } },
      )
    end
  end
end
