# frozen_string_literal: true

module Components
  # A `DeckSection` as a heading over a sideways-scrolling rail, with arrows
  # the `rail` controller shows while there is more to scroll to. The block
  # fills the rail with cards. Given a `map_path`, the heading links to the
  # section's reading map, given a `starred_path`, to its starred words, and
  # given a `flagged_path`, to its flagged words.
  class DeckRail < Components::Base
    SECTION_ATTRIBUTES = {
      class: "deck-section",
      data: { controller: "rail", action: "resize@window->rail#syncArrows" },
    }.freeze

    attr_accessor :deck_section,
                  :card_count,
                  :map_path,
                  :starred_path,
                  :flagged_path

    def initialize(
      deck_section:,
      card_count: deck_section.card_count,
      map_path: nil,
      starred_path: nil,
      flagged_path: nil
    )
      super()
      self.deck_section = deck_section
      self.card_count = card_count
      self.map_path = map_path
      self.starred_path = starred_path
      self.flagged_path = flagged_path
    end

    def view_template(&)
      section(id: deck_section.anchor, **SECTION_ATTRIBUTES) do
        render_heading
        div(class: "rail-wrap") do
          render_arrow(-1, "‹", "Scroll left")
          render_rail(&)
          render_arrow(1, "›", "Scroll right")
        end
      end
    end

    private

    def render_heading
      h2(class: "decks-section-title") do
        a(href: "##{deck_section.anchor}", class: "decks-section-link") do
          deck_section.name
        end
        span(class: "section-meta") do
          pluralize(card_count, "deck")
        end
        render_links
      end
    end

    def render_links
      link_to("Map", map_path, class: "section-map-link") if map_path
      if starred_path
        link_to("★ Starred", starred_path, class: "section-map-link")
      end
      return unless flagged_path

      link_to("⚑ Flagged", flagged_path, class: "section-map-link")
    end

    def render_rail(&)
      div(
        class: "rail",
        data: { rail_target: "rail", action: "scroll->rail#syncArrows" },
        &
      )
    end

    def render_arrow(direction, glyph, label)
      side = direction.negative? ? "left" : "right"
      button(
        type: "button",
        class: "rail-arrow rail-arrow--#{side}",
        aria: { label: },
        data: arrow_data(direction, side),
        hidden: true,
      ) { glyph }
    end

    def arrow_data(direction, side)
      {
        action: "rail#scroll",
        rail_dir_param: direction,
        rail_target: "#{side}Arrow",
      }
    end
  end
end
