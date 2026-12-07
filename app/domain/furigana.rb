# frozen_string_literal: true

# A Japanese word cut for furigana: each run of kanji with its reading over
# it, and the word's own kana with none, found by matching the word's kana
# in its reading. A reading the word's kana don't match fits nothing, and
# the word shows none.
module Furigana
  KANJI = /\p{Han}+/

  # The word's pieces, each with its reading, or nil for kana.
  def self.pairs(text, reading)
    pieces = text.scan(/\p{Han}+|\P{Han}+/)
    match = reading&.match(pattern(pieces))
    return [[text, nil]] unless match

    readings = match.captures.each
    pieces.map { [it, (readings.next if it.match?(KANJI))] }
  end

  # Whether the reading keeps the word's own kana and reads each run of
  # kanji in hiragana.
  def self.fits?(text, reading)
    reading.match?(pattern(text.scan(/\p{Han}+|\P{Han}+/)))
  end

  def self.pattern(pieces)
    parts =
      pieces.map do |piece|
        piece.match?(KANJI) ? "(\\p{Hiragana}+)" : Regexp.escape(piece)
      end
    /\A#{parts.join}\z/
  end
end
