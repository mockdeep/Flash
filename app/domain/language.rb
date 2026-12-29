# frozen_string_literal: true

# What processing a snippet needs to know about the language it is written
# in: where its sentences end, which characters make a token a word to give
# a sense, and what to ask a model about it. The segmenter gives each word
# its `forms`, each checked against the word: the form it studies under
# where that isn't the text (a simplified or lower-cased one), a Mandarin
# word's traditional form, a Japanese word's kana reading. `piece` cuts a
# sentence the segmenter fails on twice. How its entries are stored is its
# `lexicon`'s: a language without `readings` takes new senses with a gloss
# alone, and a noun in a language with `articles` takes the definite
# article that fits its form. `skips` are the
# reasons the segmenter may give for a word to get no card. A language
# written with `spaces` between its words breaks lines at them. A language
# that `respells` lets a word study under another spelling than the text's,
# which is judged and reviewed once and then remembered as a `Spelling`.
# A language whose third-person `pronouns` don't show whom they mean has
# them glossed afresh once each chapter is resolved (`Snippets::Referents`).
Language = Data.define(
  :code,
  :sentence,
  :word_char,
  :piece,
  :forms,
  :lexicon,
  :skips,
  :spaces,
  :respells,
  :pronouns,
  :prompts,
)

class Language
  # A form the segmenter gives with each word: what its answer calls it,
  # what the token keeps it as, and the check it must pass against the
  # word.
  Form = Data.define(:answer, :token, :fits)

  # A word's simplified and traditional forms are written character for
  # character.
  MANDARIN = new(
    code: "zh",
    sentence: /[^。！？\n]+[。！？]*[」』”’）》]*/,
    word_char: /\p{Han}/,
    piece: /./,
    forms: [
      Form.new("simplified", "headword", FormChecks::SAME_LENGTH),
      Form.new("traditional", "traditional", FormChecks::SAME_LENGTH),
    ],
    lexicon: Lexicon::MANDARIN,
    skips: [],
    spaces: false,
    respells: false,
    pronouns: nil,
    prompts: Snippets::Mandarin::PROMPTS,
  )
  LETTERED_PIECE = /[\p{L}\p{M}\p{N}'’-]+|\S/
  # A sentence in a language written in letters runs on past a full stop
  # after one of its titles or an initial (J. R. Ward), past an ending
  # followed by a lower-case word: the speech tag after a line of dialogue,
  # or a trailing-off ellipsis, and past punctuation inside a word, number
  # or emoticon (5.07, sh!t, =.=). A capital after it starts a new sentence,
  # for a text that leaves out the space.
  LETTERED_SENTENCE =
    lambda do |titles|
      /
        (?:
          \b(?:#{titles.join("|")}|[[:upper:]])\. |
          [.!?…]+[”»"’)*]*(?=\s+[—–]?\s*[[:lower:]]) |
          [.!?…]+(?=[^\s.!?…”»"’)*\p{Lu}]) |
          [^.!?…\n]
        )+
        [.!?…]*[”»"’)*]*
      /x
    end
  # Titles whose full stop doesn't end a sentence: Senhor, Doutora, Padre,
  # Frei, Santo and the like, and the St. of names left in English.
  PORTUGUESE_TITLES =
    "Sr Sra Srta Dr Dra Prof Profa Pe Fr Sto Sta St".split.freeze
  PORTUGUESE = new(
    code: "pt",
    sentence: LETTERED_SENTENCE.call(PORTUGUESE_TITLES),
    word_char: /\p{L}/,
    piece: LETTERED_PIECE,
    forms: [Form.new("headword", "headword", FormChecks::AS_WRITTEN)],
    lexicon: Lexicon::PORTUGUESE,
    skips: ["foreign", "name", "numeral"],
    spaces: true,
    respells: false,
    pronouns: nil,
    prompts: Snippets::Portuguese::PROMPTS,
  )
  # Ginoo, Ginang, Binibini, Doktor, and the Spanish and English titles a
  # text may keep: Santo, Santa, Mister.
  FILIPINO_TITLES =
    "G Gng Bb Dr Dra Sr Sra Srta Pe Sto Sta Mr Mrs Ms".split.freeze
  # A word keeps its accents and affixes, and studies under its standard
  # spelling.
  FILIPINO = new(
    code: "fil",
    sentence: LETTERED_SENTENCE.call(FILIPINO_TITLES),
    word_char: /\p{L}/,
    piece: LETTERED_PIECE,
    forms: [Form.new("headword", "headword", FormChecks::STANDARD_FORM)],
    lexicon: Lexicon::FILIPINO,
    skips: ["emoticon", "foreign", "name", "numeral"],
    spaces: true,
    respells: true,
    pronouns: Snippets::Filipino::PRONOUNS,
    prompts: Snippets::Filipino::PROMPTS,
  )
  # Titles whose full stop doesn't end a sentence: Sr., Dr., Ud., Fr. and
  # the like.
  SPANISH_TITLES =
    "Sr Sra Srta Dr Dra Ud Uds Vd Vds Sto Sta Fr Pbro St".split.freeze
  SPANISH = new(
    code: "es",
    sentence: LETTERED_SENTENCE.call(SPANISH_TITLES),
    word_char: /\p{L}/,
    piece: LETTERED_PIECE,
    forms: [Form.new("headword", "headword", FormChecks::AS_WRITTEN)],
    lexicon: Lexicon::SPANISH,
    skips: ["foreign", "name", "numeral"],
    spaces: true,
    respells: false,
    pronouns: nil,
    prompts: Snippets::Spanish::PROMPTS,
  )
  # A word studies as it is written, a verb with all its endings, and comes
  # with its kana reading.
  JAPANESE = new(
    code: "ja",
    sentence: /[^。！？\n]+[。！？]*[」』）]*/,
    word_char: /[\p{Han}\p{Hiragana}\p{Katakana}ー]/,
    piece: /\p{Han}+|\p{Hiragana}+|[\p{Katakana}ー]+|./,
    forms: [
      Form.new(
        "script_reading", "script_reading", Snippets::Japanese::READING_FITS
      ),
    ],
    lexicon: Lexicon::JAPANESE,
    skips: [],
    spaces: false,
    respells: false,
    pronouns: nil,
    prompts: Snippets::Japanese::PROMPTS,
  )
  ALL =
    [MANDARIN, PORTUGUESE, FILIPINO, SPANISH, JAPANESE].index_by(&:code).freeze

  def self.for(code) = ALL.fetch(code)
  def self.supported?(code) = ALL.key?(code)

  delegate :readings,
           :articles,
           :articles?,
           :traditional,
           :script_readings,
           to: :lexicon

  def word?(text) = text.to_s.match?(word_char)
  def word_chars(text) = text.scan(word_char).join

  # Whether the words rejoin to exactly the text's word characters: nothing
  # dropped, invented or substituted. Says nothing about where the
  # boundaries fall.
  def partitioned?(text, words) = word_chars(words.join) == word_chars(text)
end
