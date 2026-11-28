# frozen_string_literal: true

module Components
  # The answered card's star, in the card front's top left: stars its
  # headword to look into later, or unstars it.
  class StarButton < Components::Base
    ID = "card-star"

    def initialize(language:, headword:, star:)
      super()
      @language = language
      @headword = headword
      @star = star
    end

    def view_template
      if @star
        button_to(star_path(@star), method: :delete, **options) { "★" }
      else
        button_to(stars_path, params: { star: star_params }, **options) { "☆" }
      end
    end

    private

    def star_params = { language: @language, headword: @headword }

    def options
      {
        class: "card-star__button",
        form: { id: ID, class: "card-star" },
        aria: { label:, pressed: @star.present?.to_s },
        data: { hotkeys_target: "click", hotkey: "s" },
      }
    end

    def label = "#{@star ? "Unstar" : "Star"} #{@headword}"
  end
end
