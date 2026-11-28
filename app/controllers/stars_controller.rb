# frozen_string_literal: true

# Stars and unstars a word, then swaps every star for it on the page: the
# answered card's and each Read-tab popover's.
class StarsController < ApplicationController
  def create
    star = current_user.stars.find_or_create_by!(star_params)

    render_buttons(language: star.language, headword: star.headword, star:)
  end

  def destroy
    star = current_user.stars.find(params.expect(:id))
    star.destroy!

    render_buttons(language: star.language, headword: star.headword, star: nil)
  end

  private

  def star_params
    params.expect(star: [:language, :headword])
  end

  def render_buttons(**)
    places = Components::StarButton::PLACES.keys
    render(turbo_stream: places.map { replace_stars(place: it, **) })
  end

  def replace_stars(place:, headword:, **)
    button = Components::StarButton.new(place:, headword:, **)
    turbo_stream.replace_all(
      Components::StarButton.targets(place, headword),
      render_to_string(button),
    )
  end
end
