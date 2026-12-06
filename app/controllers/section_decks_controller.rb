# frozen_string_literal: true

# A section's page at /<section>/decks: a language's reading map
# (/mandarin/decks), or a member's own Basic or Music decks. Visitors and
# guests may open the maps. The section a member views is remembered.
class SectionDecksController < ApplicationController
  skip_before_action(:authenticate_user, if: :section)

  def show
    raise(ActiveRecord::RecordNotFound) unless section

    current_user.update!(decks_section: section.anchor) if current_user.member?
    render(view_for(section).new(section:, sections:))
  end

  private

  def sections = @sections ||= DeckSection.open_to(current_user)

  def section
    sections.find { it.anchor == params.expect(:section) }
  end

  def view_for(section)
    section.language ? Views::SectionDecks::Map : Views::SectionDecks::Rail
  end
end
