# frozen_string_literal: true

# A section of a page of decks (a user's, or the catalog's), worked out from
# what the decks are: one per language A-Z, then Basic, then Music. Built
# from the decks given, and on the catalog the sources listed there, so no
# section is ever empty.
DeckSection = Data.define(:name, :decks, :sources, :language)

class DeckSection
  FAMILIES = { "BasicDeck" => "Basic", "MusicDeck" => "Music" }.freeze

  def self.for(decks, sources: Source.none)
    language_sections(decks, sources) + family_sections(decks)
  end

  # Every section a user can open: each language they can see a list in,
  # A-Z, then for a member Basic and Music, whether or not they hold decks
  # there.
  def self.open_to(user)
    decks = user.decks
    languages = WordList.visible_to(user).distinct.pluck(:language)
    sections = languages.map { language_section(it, decks, Source.none) }
    return sections.sort_by(&:name) unless user.member?

    sections.sort_by(&:name) +
      FAMILIES.map { |type, name| new(name:, decks: decks.where(type:)) }
  end

  def self.language_sections(decks, sources)
    lists = WordList.where(id: decks.select(:word_list_id))
      .or(WordList.where(id: sources.select(:word_list_id)))
    languages = lists.distinct.pluck(:language)
    sections = languages.map { language_section(it, decks, sources) }
    sections.sort_by(&:name)
  end

  def self.language_section(language, decks, sources)
    in_language = WordList.where(language:)
    new(
      name: WordList::LANGUAGES[language],
      language:,
      decks: decks.where(word_list: in_language),
      sources: sources.where(word_list: in_language),
    )
  end

  def self.family_sections(decks)
    FAMILIES.filter_map do |type, name|
      family_decks = decks.where(type:)
      new(name:, decks: family_decks) if family_decks.exists?
    end
  end

  def initialize(name:, decks:, sources: Source.none, language: nil) = super

  def anchor = name.parameterize

  def card_count = decks.count + sources.count

  def holds?(deck) = decks.exists?(id: deck)

  # Its decks among ones already loaded, so a page holding every section
  # loads its decks once.
  def pick(loaded)
    return loaded.select { it.language == language } if language

    loaded.select { it.type == FAMILIES.key(name) }
  end

  # Its sources among ones already loaded, as #pick does for decks.
  def pick_sources(loaded)
    loaded.select { it.word_list.language == language }
  end

  # The deck to study next here: one still short of today's goal with a
  # card left to study today. A language's follows its reading map; Basic's
  # are taken by name.
  def first_unmet
    return ReadingMap::Started.new(decks:, language:).next_deck if language

    decks.goal_unmet_today.ordered.find { !it.nothing_to_study? }
  end
end
