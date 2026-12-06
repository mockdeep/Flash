# frozen_string_literal: true

module Views
  module Flags
    # A language's flagged words: open flags first, then resolved ones with
    # how each was settled, newest first. Each shows the word as it was
    # flagged, the sentence it was flagged in or the answers its card showed,
    # and the learner's note.
    class Index < Views::Base
      include Phlex::Rails::Helpers::TimeAgoInWords

      attr_accessor :section, :flags

      def initialize(section:, flags:)
        super()
        self.section = section
        self.flags = flags
      end

      def view_template
        div(class: "decks-container") do
          link_to("← Map", section_decks_path(section.anchor))
          div(class: "decks-header") do
            h1(class: "decks-title") { "Flagged #{section.name} words" }
          end
          flags.any? ? render_flags : render_empty
        end
      end

      private

      def render_empty
        div(class: "empty-state") do
          p(class: "empty-state-text") do
            <<~TEXT
              No flagged words yet. If a word looks wrong, flag it after
              answering its card, or from its popover on the Read tab.
            TEXT
          end
        end
      end

      def render_flags
        ol(class: "starred-words") do
          flags.each { |flag| li(class: "starred-word") { render_flag(flag) } }
        end
      end

      def render_flag(flag)
        div(class: "starred-word__header") do
          h2(class: "starred-word__headword") { flag.term }
          span(class: "starred-word__reading") { flag.reading } if flag.reading
        end
        p(class: "starred-word__gloss") { flag.gloss }
        render_sentence(flag)
        render_answers(flag.answers) if flag.answers
        render_note(flag)
        flag.resolved? ? render_resolution(flag) : render_open(flag)
      end

      # The sentence, while the text still has it.
      def render_sentence(flag)
        sentence = flag.snippet_sentence
        sense = flag.sense
        return unless sentence && sense

        div(class: "starred-word__example") do
          render(Components::ExampleSentence.new(sentence:, sense:))
        end
      end

      # What the card showed: what was typed, and its options, the right
      # one and the one picked marked.
      def render_answers(answers)
        typed = answers["typed"]
        p(class: "flag__typed") { "You typed: #{typed}" } if typed
        ol(class: "flag__answers") do
          answers.fetch("options", []).each do |option|
            render_option(option, answers)
          end
        end
      end

      def render_option(option, answers)
        if option == answers["correct"]
          li(class: "flag__answer flag__answer--correct") { "✓ #{option}" }
        elsif option == answers["chosen"]
          li(class: "flag__answer flag__answer--chosen") { "✗ #{option}" }
        else
          li(class: "flag__answer") { option }
        end
      end

      def render_note(flag)
        p(class: "flag__note") do
          strong { "Your note: " }
          plain(flag.note)
        end
      end

      def render_open(flag)
        ago = time_ago_in_words(flag.created_at)
        div(class: "flag__status") do
          span(class: "flag__state") { "Open · flagged #{ago} ago" }
          withdraw = { method: :delete, class: button_class(:compact) }
          button_to("Withdraw", flag_path(flag), **withdraw)
        end
      end

      def render_resolution(flag)
        div(class: "flag__status flag__status--resolved") do
          span(class: "flag__state") do
            "Resolved #{flag.resolved_at.to_date.to_fs(:long)}"
          end
          p(class: "flag__resolution") { flag.resolution }
        end
      end
    end
  end
end
