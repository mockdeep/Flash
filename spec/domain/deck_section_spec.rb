# frozen_string_literal: true

RSpec.describe DeckSection do
  describe ".for" do
    def section_names = described_class.for(default_user.decks).map(&:name)

    it "names a language section after the language" do
      create(:reading_deck, language: "zh")

      expect(section_names).to eq(["Mandarin"])
    end

    it "sorts language sections by name" do
      create(:reading_deck, language: "zh")
      create(:reading_deck, language: "pt")

      expect(section_names).to eq(["Mandarin", "Portuguese"])
    end

    it "puts Basic and then Music after the languages" do
      create(:music_deck)
      create(:deck)
      create(:reading_deck)

      expect(section_names).to eq(["Mandarin", "Basic", "Music"])
    end

    it "leaves out a family the user has no decks in" do
      create(:deck)

      expect(section_names).to eq(["Basic"])
    end

    it "leaves out decks it isn't given" do
      create(:deck, user: create(:user))

      expect(section_names).to be_empty
    end

    it "holds a language's decks in its section" do
      deck = create(:reading_deck, language: "pt")
      create(:reading_deck, language: "zh")

      section = described_class.for(default_user.decks).last
      expect(section.decks).to eq([deck])
    end

    def sections_with(sources)
      described_class.for(Deck.none, sources:)
    end

    it "makes a section for a language only its sources are in" do
      create(:source_listing)

      expect(sections_with(Source.listed).map(&:name)).to eq(["Mandarin"])
    end

    it "holds a language's sources in its section" do
      source = create(:source_listing).source

      expect(sections_with(Source.listed).first.sources).to eq([source])
    end
  end

  describe "#card_count" do
    def section_of(decks) = described_class.new(name: "Mandarin", decks:)

    it "counts each deck" do
      create_list(:reading_deck, 2)

      expect(section_of(Deck.all).card_count).to eq(2)
    end

    it "counts each source" do
      create(:source)
      section = described_class.new(
        name: "Mandarin", decks: Deck.none, sources: Source.all,
      )

      expect(section.card_count).to eq(1)
    end

    it "counts each flat deck" do
      create_list(:deck, 2)

      expect(section_of(Deck.all).card_count).to eq(2)
    end
  end

  describe ".open_to" do
    def open_sections = described_class.open_to(default_user)

    it "has a section for each language the user can see a list in" do
      create(:word_list, visibility: "public", language: "pt")

      expect(open_sections.map(&:name)).to eq(["Portuguese", "Basic", "Music"])
    end

    it "has Basic and Music for a user with no decks" do
      expect(open_sections.map(&:name)).to eq(["Basic", "Music"])
    end

    it "holds the user's decks of the section" do
      create(:music_deck)
      deck = create(:deck)

      expect(open_sections.first.decks).to eq([deck])
    end

    it "leaves another user's decks out" do
      create(:deck, user: create(:user))

      expect(open_sections.first.decks).to be_empty
    end
  end

  describe "#language" do
    it "is a language section's language" do
      create(:reading_deck, language: "pt")

      expect(described_class.for(default_user.decks).sole.language).to eq("pt")
    end

    it "is nothing for Basic" do
      create(:deck)

      expect(described_class.for(default_user.decks).sole.language).to be_nil
    end
  end

  describe "#holds?" do
    it "is true of a deck in the section" do
      deck = create(:deck)

      expect(described_class.for(default_user.decks).sole.holds?(deck))
        .to be(true)
    end

    it "is false of a deck in another section" do
      create(:deck)
      deck = create(:music_deck)

      expect(described_class.for(default_user.decks).first.holds?(deck))
        .to be(false)
    end

    it "is false of no deck" do
      create(:deck)

      expect(described_class.for(default_user.decks).sole.holds?(nil))
        .to be(false)
    end
  end

  describe "#pick" do
    def section_named(name)
      described_class.for(default_user.decks).find { it.name == name }
    end

    it "picks a language's decks" do
      deck = create(:reading_deck, language: "zh")
      create(:reading_deck, language: "pt")

      expect(section_named("Mandarin").pick(Deck.all)).to eq([deck])
    end

    it "picks a family's decks" do
      deck = create(:music_deck)
      create(:deck)

      expect(section_named("Music").pick(Deck.all)).to eq([deck])
    end
  end

  describe "#pick_sources" do
    it "picks a language's sources" do
      source = create(:source)
      create(:source, word_list: create(:word_list, language: "pt"))
      section = described_class.for(Deck.none, sources: Source.all).first

      expect(section.pick_sources(Source.all)).to eq([source])
    end
  end

  describe "#first_unmet" do
    it "skips a deck with nothing to study" do
      create(:deck, name: "Alpha")
      deck = create(:deck, name: "Zebra")
      create(:basic_card, deck:)

      section = described_class.for(default_user.decks).first
      expect(section.first_unmet).to eq(deck)
    end

    it "returns the first deck by name still under today's goal" do
      create(:basic_card, deck: create(:deck, name: "Zebra"))
      deck = create(:deck, name: "Alpha")
      create(:basic_card, deck:)

      section = described_class.for(default_user.decks).first
      expect(section.first_unmet).to eq(deck)
    end

    def level_deck(level, name)
      word_list = create(:word_list, level:, name:)

      create(:reading_deck, word_list:).tap { create(:language_card, deck: it) }
    end

    it "follows the reading map in a language" do
      [1, 2].each { create(:word_list, curriculum: true, level: it) }
      level_deck(2, "Alpha")
      deck = level_deck(1, "Zebra")

      section = described_class.for(default_user.decks).sole
      expect(section.first_unmet).to eq(deck)
    end
  end
end
