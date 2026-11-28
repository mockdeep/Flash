# frozen_string_literal: true

module Components
  # A word's star: stars its headword to look into later, or unstars it.
  # The answered card has one in its top left (with the s key), each
  # Read-tab popover one in its corner, and the starred words page one by
  # each word. Starring swaps every star for the
  # headword on the page, so each copy carries it.
  class StarButton < Components::Base
    PLACES = {
      card: { form: "card-star", button: "card-star__button" },
      lookup: {
        form: "reading-snippet__star",
        button: "reading-snippet__star-button",
      },
      page: { form: "starred-word__star", button: "starred-word__star-button" },
    }.freeze

    # A selector for every star of the headword in one place, its quotes
    # escaped.
    def self.targets(place, headword)
      escaped = headword.gsub(/["\\]/) { "\\#{it}" }
      %(.#{PLACES[place][:form]}[data-star-headword="#{escaped}"])
    end

    def initialize(language:, headword:, star:, place: :card)
      super()
      @language = language
      @headword = headword
      @star = star
      @place = place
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
      classes = PLACES[@place]
      {
        class: classes[:button],
        form: { class: classes[:form], data: form_data },
        aria: { label:, pressed: @star.present?.to_s },
        data: (hotkey if @place == :card),
      }
    end

    # Turbo Drive is off, so a star outside a frame opts in to have its
    # stream applied.
    def form_data = { star_headword: @headword, turbo: true }

    def hotkey = { hotkeys_target: "click", hotkey: "s" }

    def label = "#{@star ? "Unstar" : "Star"} #{@headword}"
  end
end
