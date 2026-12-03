# frozen_string_literal: true

module Components
  # A Read-tab popover's flag: a popover of its own to send a note saying
  # what looks wrong with the word in its sentence. The popover is shared by
  # every place that writes the word the same way, so clicking a word fills
  # in which one (`flag_controller.ts`), and a sent note swaps in a fresh
  # form with thanks.
  class LookupFlag < Components::Base
    attr_accessor :deck, :lookup_id

    # A sent form comes back with the flag's word, so it can be sent again
    # without the word being clicked again.
    def self.form(deck:, lookup_id:, flag: nil, message: nil)
      place = {
        sentence_id: flag&.snippet_sentence_id,
        token_index: flag&.token_index,
      }
      FlagForm.new(
        id: "#{lookup_id}-flag-form",
        url: Rails.application.routes.url_helpers.deck_flags_path(deck),
        fields: { lookup: lookup_id, **place },
        message:,
      )
    end

    def initialize(deck:, lookup_id:)
      super()
      self.deck = deck
      self.lookup_id = lookup_id
    end

    def view_template
      div(class: "reading-snippet__flag") { render_button }
      div(id: popover_id, popover: true, class: "flag-popover") do
        render(self.class.form(deck:, lookup_id:))
      end
    end

    private

    def popover_id = "#{lookup_id}-flag"

    def render_button
      button(
        type: "button",
        class: "reading-snippet__flag-button",
        popovertarget: popover_id,
        aria: { label: "Flag this word" },
      ) { "⚐" }
    end
  end
end
