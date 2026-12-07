# frozen_string_literal: true

class Language
  # The checks a form the segmenter gives must pass against its word.
  module FormChecks
    SAME_LENGTH = ->(text, form) { form.length == text.length }
    # An abbreviation (Sr., Pe.) studies under the word it stands for, which
    # keeps its letters in order from the first.
    ABBREVIATION =
      lambda do |text, form|
        letters = text.delete_suffix(".").chars.map { Regexp.escape(it) }
        text.end_with?(".") && form.match?(/\A#{letters.join("[^.]*")}[^.]*\z/i)
      end
    # In a language written in letters, a word studies under its own form,
    # lower-cased unless it is a name or a title before one, and an
    # abbreviation under the word written out.
    AS_WRITTEN =
      lambda do |text, form|
        form.casecmp?(text) || ABBREVIATION.call(text, form)
      end
    BARE_LETTERS =
      ->(text) { text.unicode_normalize(:nfd).gsub(/\p{M}/, "").downcase }
    # A word the text spells informally studies under its standard spelling,
    # which nothing mechanical can check. Dropping an accent is still refused.
    STANDARD_FORM =
      lambda do |text, form|
        AS_WRITTEN.call(text, form) ||
          (form.present? && BARE_LETTERS.call(text) != BARE_LETTERS.call(form))
      end
  end
end
