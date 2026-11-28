# frozen_string_literal: true

# Stars and unstars a word, then swaps the star button for its new state.
class StarsController < ApplicationController
  def create
    star = current_user.stars.find_or_create_by!(star_params)

    render_button(language: star.language, headword: star.headword, star:)
  end

  def destroy
    star = current_user.stars.find(params.expect(:id))
    star.destroy!

    render_button(language: star.language, headword: star.headword, star: nil)
  end

  private

  def star_params
    params.expect(star: [:language, :headword])
  end

  def render_button(**)
    render(
      turbo_stream: turbo_stream.replace(
        Components::StarButton::ID,
        render_to_string(Components::StarButton.new(**)),
      ),
    )
  end
end
