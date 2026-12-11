# frozen_string_literal: true

module Backbones
  # Carries on with a draft that stopped, once a person has looked at it:
  # the writer's loop again from the stopped draft, saved as Run saves a
  # text, or stopped again. A draft that stopped on a second REWORK first
  # takes that review's problems, unless `fixed` says a person has already
  # dealt with them. Returns a line for the text, then its heading when it
  # was written.
  module Resume
    def self.call(name, chapter, level, fixed = nil)
      backbone = Backbone.find(name)
      level = backbone.level(level)
      start = start(backbone, level, chapter, fixed.present?)
      lemmas = Lemmas.in(backbone.language)
      outcome = Write.call(backbone, level, chapter, lemmas:, start:)

      saved(backbone, level, chapter, outcome)
    end

    def self.start(backbone, level, chapter, fixed)
      trouble = backbone.trouble_path(level, chapter)
      unless trouble.exist?
        raise ArgumentError, "No stopped draft for #{chapter} #{level.code}"
      end

      note = trouble.read
      feedback = last_rework(note) unless fixed
      draft = stopped_draft(backbone, level, chapter, note)
      Write::Start.new(draft:, feedback:)
    end

    def self.stopped_draft(backbone, level, chapter, note)
      Draft::Text.new(
        title: note[/^Title: (.*)$/, 1],
        translation: note[/^Translation: (.*)$/, 1],
        text: backbone.draft_path(level, chapter).read.strip,
      )
    end

    # The problems of the review a draft stopped on, when it stopped on one.
    def self.last_rework(note)
      return if note.lines.first.exclude?(Write::LAST_REWORK)

      problems = note.scan(/^Review \d+: REWORK\n(.+)$/).last.first
      { problems: JSON.parse(problems) }
    end

    def self.saved(backbone, level, chapter, outcome)
      backbone.draft_path(level, chapter).delete
      backbone.trouble_path(level, chapter).delete
      headings = []
      line = Run.save(backbone, level, chapter, outcome, headings)

      [line, *Run.heading_lines(headings)]
    end
  end
end
