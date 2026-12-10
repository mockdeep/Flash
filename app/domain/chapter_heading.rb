# frozen_string_literal: true

# A backbone chapter's heading as its snippet carries it: its number and
# title, numbered by its Roman numeral ("II -- Torrente de loucos") or, for a
# backbone in a language that writes them, in kanji, after an ideographic
# space; or its kanji number alone where the title is only that, as in an
# original that numbers its parts. `numbers` is the chapter's place, then a
# part's place within it where a long chapter is split, joined in kanji by
# the particle no and in digits by a dot.
module ChapterHeading
  KANJI_DIGITS = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"].freeze

  def self.call(numeral:, numbers:, title:, translation:, kanji: false)
    return roman(numeral, title, translation) unless kanji

    number = numbers.map { kanji_number(it) }.join("の")
    if title == number
      { heading: number, heading_translation: numbers.join(".") }
    else
      {
        heading: "#{number}　#{title}",
        heading_translation: "#{numbers.join(".")} — #{translation}",
      }
    end
  end

  def self.roman(numeral, title, translation)
    {
      heading: "#{numeral} — #{title}",
      heading_translation: "#{numeral} — #{translation}",
    }
  end

  # Up to 99: ten is a lone ten, twenty-one is two, ten, one.
  def self.kanji_number(number)
    tens, ones = number.divmod(10)
    [
      (KANJI_DIGITS[tens] if tens > 1),
      ("十" if tens.positive?),
      KANJI_DIGITS[ones],
    ].join
  end
end
