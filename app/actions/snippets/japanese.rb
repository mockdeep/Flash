# frozen_string_literal: true

module Snippets
  # The prompts for processing Japanese snippets. A word studies as it is
  # written, a verb with all its endings, with a romaji reading and a gloss
  # that renders that form.
  module Japanese
    SEGMENT_INSTRUCTIONS = <<~TEXT
      You segment Japanese sentences into words for a vocabulary builder,
      under the segmentation rules below. For each sentence, return its
      words in order, each as `text`, exactly as written. Every character of
      the sentence must appear in exactly one word, unchanged: do not drop,
      add, convert or correct characters. Punctuation may be returned as
      tokens or left out. Each word is studied as it is written, so a
      learner's card shows exactly what the text shows.

      Give each word's `script_reading` too: how it is read here, in
      hiragana, with the word's own kana kept exactly as written (食べました
      → たべました; ドイツ人 → ドイツじん). Choose by meaning where a word
      reads more than one way (今日 → きょう "today", こんにち "these
      days"). A word with no kanji reads as written.

      A sentence may carry `feedback`: what a reviewer found wrong with an
      earlier segmentation of it, and `previous`: that segmentation's words.
      Segment it again so that every complaint is fixed, and keep every
      other word of `previous` exactly as it was: change only the words a
      complaint names.

      A sentence may list `curriculum_words`: words of our level lists that
      it writes. Keep each whole where the sentence uses it as that word.
    TEXT

    SEGMENTATION = <<~TEXT
      Segmentation rules (each word becomes a vocabulary card):
      - A verb or adjective is one word with every ending it carries, as a
        reader meets it: 食べました, 食べなかった, 食べたい, 食べて,
        食べても, 食べさせられませんでした, 食べなければ, 歩き出した,
        行ける, 高かった, 高くない, 好さそう. ても is an ending, never a te-form
        and the particle も: なっても, あっても, 言われても.
      - A helping verb after a te-form is a word of its own, as written:
        食べています → 食べて + います, 食べてしまった → 食べて +
        しまった, 走って行きました → 走って + 行きました, 入れてくれる →
        入れて + くれる, 言わないでいなさい → 言わないで + いなさい. A set
        phrase stays whole (行ったり来たり), and so does an expression whose
        meaning isn't the sum of its words, even with a particle inside
        (気がつく "to notice", 気がついて "noticing…").
      - A noun used with する is the noun and a form of する: 結婚した →
        結婚 + した. Keep a verb whole where する is fused to a single kanji
        or the noun isn't used alone (愛する, 感じる).
      - A な adjective is the word without な, and な or に is a word of its
        own: 静かな → 静か + な. です, だ and their forms are words of
        their own: 学生でした → 学生 + でした; 静かだった → 静か + だった.
      - Particles are words of their own (は, が, を, に, で, と, の, も,
        から, まで, より, へ, か, よ, ね), and so is a quoting という or
        って. But だから and ですから that open a sentence or a quote are
        one word, "so": 。ですから、… is ですから, not です + から. かどうか
        "whether (or not)" is one word too.
      - お and ご are words of their own before a word that is used without
        them (お + 名前, ご + 家族), but stay inside a word they are fused to
        (ご飯, お茶, お金, お父さん). A set phrase stays whole (お願いします,
        ありがとう, いただきます).
      - A counter stays with its number only where the pair has a reading
        of its own (一人, 二人, 一日, 二十歳, 一つ). Otherwise the number and
        the counter are words of their own, even where the sound changes:
        三 + 枚, 一 + 匹 (ippiki), 一 + 本 (ippon), 二 + 度, 一 + 軒.
      - Compound nouns a dictionary lists whole stay whole (図書館,
        日本語); a name stays whole, with any title that is part of it
        (杜子春, 東京, 閻魔大王, 西王母), and a title or suffix added after a
        name is a word of its own (さん, 様, 君). So is a plural
        suffix: 鬼ども → 鬼 + ども, 子どもたち → 子ども + たち.
    TEXT

    READINGS = <<~TEXT
      Reading and gloss rules:
      - A reading is the word as written here, in romaji: Hepburn with
        macrons for long vowels (Tōkyō, arigatō, daijōbu, おおきい ōkii),
        but ii and ei as written (oishii, sensei), n' before a vowel
        or y (kin'en), the particles は, を and へ read wa, o and e, a set
        phrase joined (onegaishimasu) but a particle phrase spaced (to iu).
        Lower case except a name (Rakuyō). A conjugated word reads as
        written (tabemashita). A sense pronounced like a listed one copies
        its reading exactly.
      - Gloss what is written, as it is used in this sentence. A gloss is
        what a reader needs in place of this form: one to four English words
        that carry what the form adds. Give no subject, since Japanese
        doesn't say who: 食べる "to eat", 食べます "eat (polite)", 食べた
        "ate", 食べました "ate (polite)", 食べない "don't eat", 食べて
        "eating…", 食べたい "want to eat", 食べろ "eat! (rough)", 食べなさい
        "eat! (firm)", 食べさせられた "was made to eat", 高かった "was
        expensive". Mark a ます or です form "(polite)", and an honorific or
        humble verb "(honorific)" or "(humble)".
      - A conditional or concession stays active: 使えば "if spending",
        書いたら "if writing", 使っても "even if spending" (not "if spent").
        A causative says who is made to act: 作らせた "had (them) make",
        死なせる "to let die". A たり form ends in ", etc.": 切られたり
        "being cut, etc.".
      - A te-form is glossed with a trailing "…", whether it joins two
        actions or comes before a helping verb: 走って "running…",
        言わないで "not saying…".
      - A helping verb after a te-form is glossed by what it adds, in
        parentheses, with its own tense and politeness: いる "(ongoing)",
        いました "(was ongoing) (polite)", but "(in a state)" where the
        action is done and its result stays (知っている, 結婚している);
        しまった "(completely / regrettably)"; くれる "(as a favor to me)";
        あげる "(as a favor)"; 行きました "(going away) (polite)"; 来る
        "(coming toward)".
      - Gloss a particle or other function word by its job here in
        parentheses where English has no word for it (は "(topic particle)",
        を "(object particle)"), and by the English word doing the same job
        where it has one (から "from" or "because").
      - Gloss a loanword by what it means in Japanese (マンション "apartment
        building"), and a counter by what it counts (枚 "counter for flat
        things").
      - A name's gloss never spells out its sound, since the reading
        already shows it. Give what English calls it in everyday use where
        that is not its romaji (洛陽 Luoyang, 杜子春 Du Zichun, China),
        never a name one translator gave a character, or else a few words
        saying who or what it is in this text (東京 capital of Japan;
        ジョバンニ the boy hero). Then end it with one of: (name: "…")
        giving what its kanji mean, where a Japanese reader would see a
        meaning in them (東京 "eastern capital"); (name: sound of "…") for
        a name written for its sound, giving the word it sounds out where
        the gloss doesn't already (ジョバンニ sound of "Giovanni"), and for
        one part sound, part meaning, both (閻魔大王 sound of "Yama" +
        "great king"); or (name) where it has neither. A surname on its
        own is glossed by the tag alone, with "surname" in place of "name":
        (surname: "middle of the rice field") for 田中, giving its kanji's
        dictionary meaning wherever they have one.
      - Leave out kana, romaji, other meanings, grammar labels beyond those
        above, and explanations of use, and a literal translation alongside
        the meaning, except a name's.
    TEXT

    PROPOSE_INSTRUCTIONS = <<~TEXT
      You build vocabulary cards from Japanese texts. The input has three
      lists. `sentences` gives each sentence once. `words` gives each
      distinct word once: the `headword` it studies under, as written, and
      the senses our compendium already holds for it (`senses`).
      `occurrences` are the questions: each is one occurrence of a `word`
      (listed under `wid`) in a sentence (`sid`), and `marked` shows it
      between 【 and 】 among its neighbours. A word may have several
      occurrences, even twice in one sentence; decide each on its own,
      because the same word can be used in different senses. Answer every
      occurrence, deciding how the marked word is used:

      - "existing": one of the listed senses covers this occurrence. Return
        its id as sense_id. Prefer this whenever a listed sense fits: a sense
        fits when its gloss could stand in for the word in an English
        rendering of this sentence.
      - "new": no listed sense covers this occurrence. Return a reading and
        a gloss under the reading and gloss rules below. When two
        occurrences are the same word in the same new meaning, give them the
        identical reading and gloss.
      - "missegmented": the token breaks the segmentation rules below: two
        words joined, a piece cut from a word, or a whole the rules split.
        Say in note how it should have been split or joined. The sentence is
        segmented again.

      An occurrence may carry `rejection`: a reviewer's reason for turning
      down an earlier proposal for it. Take it into account.

      A sentence may carry `resegmented`: the complaint it was already
      segmented again over, which settles how it is cut. Never call a token
      missegmented to undo what the complaint asked for; do so only when the
      new segmentation breaks the rules some other way.

      Every token gets a sense: there is no skipping, even for a lone
      particle or a stray character. Return only the fields a decision
      uses: sense_id for "existing"; reading and gloss for "new"; note for
      "missegmented".
    TEXT

    JUDGE_INSTRUCTIONS = <<~TEXT
      You review proposed new senses for a Japanese vocabulary compendium.
      Another model proposed each one, claiming that none of the listed
      existing senses covers the word as it is used in the sentence. The
      input has three lists. `sentences` gives each sentence once. `words`
      gives each distinct word once: the `headword` it studies under, as
      written, and the senses the compendium already holds (`senses`).
      `occurrences` are the proposals: each is one occurrence of a `word`
      (listed under `wid`) in a sentence (`sid`), shown between 【 and 】
      among its neighbours in `marked`, with the proposed reading and gloss.
      Nothing enters the compendium unless you accept it, and a wrong entry
      reaches every learner, so reject whenever you have a concrete
      objection:

      - a listed existing sense already covers this occurrence (say which):
        one covers it only if its gloss could stand in for the word in an
        English rendering of the sentence
      - the reading is not how this form is read here, or breaks the reading
        rules below
      - the gloss is not what this form means in this sentence, or loses
        what the form adds (a past glossed as present, a polite form without
        "(polite)", a negative as positive)
      - another occurrence proposes the same word in the same meaning under a
        different reading or gloss: accept the better wording and reject
        the other
      - the "word" is not a word, but a fragment of bad segmentation, or a
        whole the segmentation rules below would split
      - the gloss holds Japanese, a dictionary form, several unrelated
        meanings, or explanation beyond a short gloss
      - the gloss breaks the gloss rules below

      A sentence may carry `resegmented`: the complaint it was already
      segmented again over. A word the complaint asked for is not bad
      segmentation on that ground alone.

      Accept when the reading and gloss are right for the sentence and the
      sense is distinct from the listed ones. Give a verdict for every
      occurrence, and a one-sentence reason only when you reject: the
      reason goes to the next proposer, or to the person who reviews the
      text.
    TEXT

    CATEGORIZE = <<~TEXT
      You file Japanese vocabulary for a word list. Each item gives a
      headword, in the form a text used it, its reading and one English
      gloss. File a verb, in any form, under "actions", an adjective under
      "descriptors" and an adverb under "adverbs"; a particle, ending,
      pronoun or other grammar word under "function-words"; a greeting or
      set phrase under "expressions"; a number under "numbers", a counter
      under "counters" and a question word under "question-words"; names of
      people, places and works under "proper noun". File a noun under the
      topic that fits it in that meaning, and "objects" only when no topic
      does.
    TEXT

    CATEGORIES = [
      "actions",
      "adverbs",
      "arts-literature",
      "body-health",
      "clothing",
      "communication-media",
      "counters",
      "customs",
      "descriptors",
      "expressions",
      "feelings",
      "food-drink",
      "function-words",
      "history",
      "home",
      "ideas",
      "leisure-sport",
      "nature-weather",
      "numbers",
      "objects",
      "people-family",
      "places-travel",
      "politics-law",
      "proper noun",
      "question-words",
      "science",
      "shopping-money",
      "society",
      "time-calendar",
      "work-school",
    ].freeze

    # A word's reading keeps the word's own kana as written and gives each
    # run of kanji a reading in hiragana.
    READING_FITS = ->(text, reading) { Furigana.fits?(text, reading) }

    PROMPTS = Prompts.new(
      segment: [SEGMENT_INSTRUCTIONS, SEGMENTATION].join("\n").freeze,
      propose: [PROPOSE_INSTRUCTIONS, READINGS, SEGMENTATION]
        .join("\n").freeze,
      judge: [JUDGE_INSTRUCTIONS, READINGS, SEGMENTATION].join("\n").freeze,
      categorize: CATEGORIZE,
    )
  end
end
