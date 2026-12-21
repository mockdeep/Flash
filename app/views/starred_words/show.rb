# frozen_string_literal: true

module Views
  module StarredWords
    # A language's starred words, newest first: each with its star,
    # dictionary links and every reading and meaning, each meaning with a
    # few sentences from the texts the learner may read.
    class Show < Views::Base
      attr_accessor :section, :words

      def initialize(section:, words:)
        super()
        self.section = section
        self.words = words
      end

      def view_template
        div(class: "decks-container") do
          link_to("← Map", section_decks_path(section.anchor))
          div(class: "decks-header") do
            h1(class: "decks-title") { "Starred #{section.name} words" }
          end
          words.words.any? ? render_words : render_empty
        end
      end

      private

      def render_empty
        div(class: "empty-state") do
          p(class: "empty-state-text") do
            <<~TEXT
              No starred words yet. Star a word after answering its card, or
              from its popover on the Read tab.
            TEXT
          end
        end
      end

      def render_words
        ol(class: "starred-words") do
          words.words.each do |word|
            li(class: "starred-word") { render_word(word) }
          end
        end
      end

      def render_word(word)
        headword = word.headword
        language = words.language
        div(class: "starred-word__header") do
          h2(class: "starred-word__headword") { headword }
          render(star_button(word))
          render(Components::DictionaryLinks.new(language:, headword:))
        end
        word.entries.each { render_entry(it) }
      end

      def star_button(word)
        Components::StarButton.new(
          language: words.language,
          headword: word.headword,
          star: word.star,
          place: :page,
        )
      end

      def render_entry(entry)
        senses = entry.senses.sort_by(&:id)
        div(class: "starred-word__entry") do
          render_term(entry)
          ul(class: "starred-word__senses") do
            senses.each { |sense| li { render_sense(sense) } }
          end
        end
      end

      def render_term(entry)
        reading = entry.reading
        p(class: "starred-word__term") do
          plain(entry.term)
          span(class: "starred-word__reading") { reading } if reading
        end
      end

      def render_sense(sense)
        p(class: "starred-word__gloss") { sense.shown_gloss }
        examples = words.examples(sense)
        return if examples.empty?

        ul(class: "starred-word__examples") do
          examples.each do |sentence|
            li(class: "starred-word__example") do
              render(Components::ExampleSentence.new(sentence:, sense:))
            end
          end
        end
      end
    end
  end
end
