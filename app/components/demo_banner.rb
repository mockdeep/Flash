# frozen_string_literal: true

module Components
  # Over a demo's study page: sign up, how it works, and on a language deck
  # a way back to its reading map to pick another list.
  class DemoBanner < Components::Base
    attr_accessor :deck

    def initialize(deck:)
      super()
      self.deck = deck
    end

    def view_template
      div(class: "demo-banner") do
        p(class: "demo-banner__text") do
          plain("You're trying a demo. ")
          link_to("Sign up free", new_account_path, class: "demo-banner__link")
          plain(" to save your progress, or see ")
          link_to("how it works", guide_path, class: "demo-banner__link")
          plain(".")
          render_map_link if deck.language
        end
      end
    end

    private

    def render_map_link
      name = WordList::LANGUAGES[deck.language]

      plain(" Pick another list from the ")
      link_to(
        "#{name} map",
        section_decks_path(name.parameterize),
        class: "demo-banner__link",
      )
      plain(".")
    end
  end
end
