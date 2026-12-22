# frozen_string_literal: true

class Lexicon
  # The rules the refiner adds for Spanish.
  module Spanish
    RULES = <<~TEXT
      Spanish rules: a noun's entry is the noun with the definite article
      that fits its gender and number in `article`: `article` la and
      headword casa. A feminine noun that takes el before a stressed a (el
      agua) keeps el. A gloss leaves out "the". An adjective has no
      article (enfermo "sick"); its use as a noun for whoever or whatever
      has that quality is an entry of its own, with the article that fits
      (el técnico "technician", la técnica "technician").
    TEXT
  end
end
