# frozen_string_literal: true

module Components
  # Links to look a headword up elsewhere: Wiktionary at the language's
  # section, and MDBG for Mandarin.
  class DictionaryLinks < Components::Base
    # Wiktionary files these languages under other names.
    WIKTIONARY_SECTIONS = { "zh" => "Chinese", "fil" => "Tagalog" }.freeze

    def initialize(language:, headword:)
      super()
      @language = language
      @word = ERB::Util.url_encode(headword)
    end

    def view_template
      div(class: "starred-word__dictionaries") do
        links.each do |name, url|
          a(href: url, target: "_blank", rel: "noopener") { name }
        end
      end
    end

    private

    def links
      wiktionary = "https://en.wiktionary.org/wiki/#{@word}##{section}"
      mdbg = "https://www.mdbg.net/chinese/dictionary?wdqb=#{@word}"
      { "Wiktionary" => wiktionary, "MDBG" => (mdbg if @language == "zh") }
        .compact
    end

    def section
      WIKTIONARY_SECTIONS[@language] || WordList::LANGUAGES[@language]
    end
  end
end
