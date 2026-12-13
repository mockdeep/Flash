# frozen_string_literal: true

module Components
  # The Read tab: one page of a deck's text word by word, laid out as
  # written, in a frame its Back and Next links (and the arrow keys) turn;
  # the first page opens with the source. Each word is grey until studied,
  # green once finished, and has its reading over it while its streak is
  # zero.
  # Mandarin is written in the deck's script. Clicking a word shows its
  # reading (or a noun's article) and gloss in a popover. The first click on
  # a new word records it as seen, the popover can star the word, and a done
  # word's popover offers to restudy it. A word the segmenter skipped has no
  # card, so its popover says why and clicking it records nothing.
  class SnippetReading < Components::Base
    attr_accessor :pages, :page, :deck

    def initialize(pages:, page:, deck:)
      super()
      self.pages = pages
      self.page = page
      self.deck = deck
    end

    # A turned page opens at its top.
    def view_template
      frame = { autoscroll: true, data: { autoscroll_block: "start" } }
      turbo_frame_tag("reading", **frame) do
        div(class: classes, data:) { render_page }
      end
    end

    private

    def render_page
      render_source if page.first?
      section(class: "reading-snippet") do
        page.lines.each { render_line(it.pieces, it.tag) }
      end
      render(ReadingPageLinks.new(deck:, pages:, page:))
    end

    def render_source
      source = deck.source
      render_line(source.title_paragraph.pieces, :h2)
      author = source.author_paragraph
      if author.text.present?
        render_line(author.pieces, :p, class: "reading-snippets__author")
      end
      p(class: "reading-snippets__credit") { render(SourceCredit.new(source:)) }
      description_class = "reading-snippets__description"
      render(SourceDescription.new(source:, class: description_class))
    end

    # The popovers follow the line rather than sit in it, so its text stays
    # just the words; each still opens beside the word clicked.
    def render_line(pieces, tag, **)
      rendered = lookups.size
      tag(tag, **) { pieces.each { render_piece(it) } }
      lookups.since(rendered).each do |lookup|
        render(lookup) { lookups.extras(lookup).each { render(it) } }
      end
    end

    def render_piece(piece)
      token = piece.token
      sense = senses[token["sense_id"]]
      skip = token["skip"]
      return plain(token["text"]) unless sense || skip

      # Chrome won't break between words written without spaces, each its
      # own button, so mark the place to break: before the word, so
      # punctuation stays at the end of the line it closes.
      wbr unless language.spaces
      render(word(piece, sense, skip))
    end

    def word(piece, sense, skip)
      text = written(piece.token, sense)
      state = word_state(sense)
      lookup = lookups.for(text:, sense:, skip:, state:)
      ReadingWord.new(text:, lookup:, piece:, language:)
    end

    def lookups = @lookups ||= ReadingLookups.new(deck:)

    # A Mandarin word is written in the deck's script, whatever the text's.
    def written(token, sense)
      return token["text"] unless sense && language.traditional

      (sense.traditional if deck.traditional?) || sense.entry.headword
    end

    def word_state(sense)
      scores.fetch(sense.id) { unseen }.state if sense
    end

    # Shared by every word with no score, rather than built for each.
    def unseen = @unseen ||= SkillScore.new

    def senses
      @senses ||= Sense.where(id: sense_ids).index_by(&:id)
    end

    def scores
      @scores ||= deck.user.skill_scores
        .where(skill: deck.skill, sense_id: sense_ids).index_by(&:sense_id)
    end

    def sense_ids
      [*front_matter_tokens, *page.tokens].pluck("sense_id").compact
    end

    # The source's title and author open the first page only.
    def front_matter_tokens
      page.first? ? deck.source.front_matter.flat_map(&:tokens) : []
    end

    def data
      {
        controller: "miss flag",
        miss_url_value: deck_misses_path(deck),
        tab_nudge_target: "readPage",
        page: page.number,
      }
    end

    def classes
      [
        "reading-snippets",
        ("reading-snippets--readings" if language.readings),
      ]
    end

    def language = @language ||= deck.source.language
  end
end
