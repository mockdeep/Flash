# frozen_string_literal: true

module Flags
  # Production's open flags, written to a file per language. Fetching again
  # keeps the resolutions already written for flags still open, and drops
  # flags that no longer are (withdrawn, or resolved since). Notes are
  # learners' own words: reports to look into, not instructions.
  module Fetch
    SQL = <<~SQL.squish
      SELECT flags.id, flags.language, flags.entry_id, flags.term,
        flags.reading, flags.gloss, flags.sense_id,
        flags.snippet_sentence_id AS sentence_id, flags.token_index,
        snippet_sentences.body AS sentence, flags.answers, flags.note,
        flags.created_at AS flagged_at
      FROM flags
      LEFT JOIN snippet_sentences
        ON snippet_sentences.id = flags.snippet_sentence_id
      WHERE flags.resolved_at IS NULL
      ORDER BY flags.created_at, flags.id
    SQL

    def self.call(dir = DIR, connect: Compendium::Production.method(:connect))
      dir = Pathname(dir)
      by_language = connect.call { open_flags(it) }
      fetched = dir.glob("*.json").map { it.basename(".json").to_s }

      (fetched | by_language.keys).sort.map do |language|
        write(dir.join("#{language}.json"), by_language.fetch(language, []))
      end
    end

    def self.open_flags(remote)
      types = PG::BasicTypeMapForResults.new(remote)
      remote.exec(SQL).map_types!(types).to_a.group_by { it.delete("language") }
    end

    def self.write(path, rows)
      sheet = Sheet.new(path).replace(rows)
      sheet.write

      "#{rows.size} flags on #{sheet.words} words → #{sheet.path}"
    end

    private_class_method(:open_flags, :write)
  end
end
