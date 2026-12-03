# frozen_string_literal: true

module Components
  # A Read-tab page's popovers. A long text repeats its words, so every
  # place that writes a word the same way shares one. The spelling counts,
  # since a popover may show the word studied where the text writes it
  # otherwise (D. for Dona). Each word's popover has its star and
  # flag, but a guest's would go with them, so a demo has neither.
  class ReadingLookups
    def initialize(deck:)
      @deck = deck
      @lookups = {}
    end

    delegate :size, to: :@lookups

    def for(text:, sense:, skip:, state:)
      key = [sense&.id, skip, text.downcase]
      id = "lookup-#{size + 1}"
      @lookups[key] ||= ReadingLookup.new(id:, text:, sense:, skip:, state:)
    end

    # The popovers added after the first count.
    def since(count) = @lookups.values.drop(count)

    # A word's star and flag, which a guest has none of.
    def extras(lookup)
      sense = lookup.sense
      return [] if sense.nil? || @deck.user.guest?

      [star(sense), LookupFlag.new(deck: @deck, lookup_id: lookup.id)]
    end

    private

    def star(sense)
      headword = sense.entry.headword
      language = @deck.language
      star = stars[headword]
      StarButton.new(language:, headword:, star:, place: :lookup)
    end

    def stars
      @stars ||=
        @deck.user.stars.where(language: @deck.language).index_by(&:headword)
    end
  end
end
