# frozen_string_literal: true

module Snippets
  # Finish's step that gives a word's entry the reading in its own script
  # the segmenter found for it (Japanese kana), where the entry has none
  # yet, so a list word gets one the first time a text uses it.
  module RecordScriptReadings
    def self.call(snippet)
      return unless snippet.language.script_readings

      snippet.sentences_with_front_matter.each do |sentence|
        sentence.tokens.each { record(it) }
      end
    end

    def self.record(token)
      sense_id, reading = token.values_at("sense_id", "script_reading")
      return unless sense_id && reading

      entry = Sense.find(sense_id).entry
      entry.update!(script_reading: reading) unless entry.script_reading
    end
  end
end
