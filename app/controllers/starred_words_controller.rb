# frozen_string_literal: true

# A language's starred words at /<section>/starred, for a language section
# the user can see.
class StarredWordsController < ApplicationController
  def show
    anchor = params.expect(:section)
    section =
      DeckSection.open_to(current_user)
        .find { it.language && it.anchor == anchor } ||
      raise(ActiveRecord::RecordNotFound)

    words = StarredWords.new(user: current_user, language: section.language)
    render(Views::StarredWords::Show.new(section:, words:))
  end
end
