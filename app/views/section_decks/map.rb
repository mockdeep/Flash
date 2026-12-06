# frozen_string_literal: true

module Views
  module SectionDecks
    # A language's page: its reading map.
    class Map < Views::Base
      attr_accessor :section, :sections

      def initialize(section:, sections:)
        super()
        self.section = section
        self.sections = sections
      end

      def view_template
        chart = ::ReadingMap::Chart.new(
          user: current_user, language: section.language,
        )

        div(class: "reading-map__header") do
          render(Components::SectionSelector.new(sections:, current: section))
          render_member_links if current_user.member?
        end
        render(Components::MapChart.new(chart:))
      end

      private

      def render_member_links
        render_starred_link
        render_flagged_link
      end

      def render_starred_link
        link_to(
          "★ Starred words",
          section_starred_path(section.anchor),
          class: "section-map-link",
        )
      end

      def render_flagged_link
        link_to(
          "⚑ Flagged words",
          section_flags_path(section.anchor),
          class: "section-map-link",
        )
      end
    end
  end
end
