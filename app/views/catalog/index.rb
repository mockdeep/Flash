# frozen_string_literal: true

module Views
  module Catalog
    class Index < Views::Base
      attr_accessor :deck_sections

      def initialize(deck_sections:)
        super()
        self.deck_sections = deck_sections
      end

      def view_template
        div(class: "catalog-container") do
          render_header

          if deck_sections.empty?
            render_empty_state
          else
            render_deck_sections
          end
        end
      end

      private

      def render_header
        div(class: "catalog-header") do
          h1(class: "catalog-title") { "Deck Catalog" }
          p(class: "catalog-subtitle") { subtitle }
        end
      end

      def subtitle
        if member?
          "Browse public decks and add them to your collection."
        else
          "Try any deck without an account. Demos include the first " \
            "#{Deck::GUEST_CARD_LIMIT} cards — no sign-up required."
        end
      end

      def render_empty_state
        div(class: "empty-state") do
          div(class: "empty-state-icon") { "📖" }
          h2(class: "empty-state-title") { "No Public Decks Yet" }
          p(class: "empty-state-text") do
            "Public decks will appear here when they become available."
          end
        end
      end

      # The decks and sources load once for every rail, so their owners,
      # lists and sources load once too.
      def render_deck_sections
        decks = Deck.publicly_visible.ordered.with_entry_counts.to_a
        sources = Source.listed.with_entry_counts.to_a

        deck_sections.each do |deck_section|
          entries = rail_entries(
            deck_section.pick(decks),
            deck_section.pick_sources(sources),
          )
          render_rail(deck_section, entries)
        end
      end

      def render_rail(deck_section, entries)
        rail = Components::DeckRail.new(
          deck_section:,
          card_count: entries.size,
          map_path: map_path(deck_section),
        )
        render(rail) do
          entries.each do |deck, source|
            render(Components::CatalogRailCard.new(deck:, source:))
          end
        end
      end

      def map_path(deck_section)
        return unless deck_section.language

        section_decks_path(deck_section.anchor)
      end

      # Public decks and listed sources, by name; a source shows through its
      # preview deck.
      def rail_entries(decks, sources)
        entries =
          decks.map { [it, nil] } + sources.map { [it.preview_deck, it] }
        entries.sort_by { |deck, _| deck.name }
      end

      def member? = current_user.logged_in? && !current_user.guest?
    end
  end
end
