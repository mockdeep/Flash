# frozen_string_literal: true

module Snippets
  # The prompts for processing Spanish snippets. A word studies under the
  # form it has in the text (an abbreviation written out), with no reading,
  # and its gloss renders that form.
  module Spanish
    SEGMENTATION = <<~TEXT
      Segmentation rules. A word is what a learner would look up as one
      card, in the form the text gives it.
      1. Keep every word in its form here: never reduce a verb to its
         infinitive or a noun or adjective to its masculine singular
         ("hablábamos" stays "hablábamos", "bonitas" stays "bonitas").
      2. A word written as one stays one: a contraction (al, del, and old
         ones such as desta, dél, dello) and a verb with pronouns joined to
         it (dímelo, levantarse, sentándose, tomalle).
      3. A pronoun written apart from its verb is a word of its own (me lo
         dio → me, lo, dio), except a reflexive pronoun right before its verb
         that changes what the verb means: the two are one word (se va
         "leaves", me levanto "I get up", se ríe, se queda, me siento "I sit
         down", se quita "takes off"). In a compound tense the whole verb
         joins it (se había ido "had left", me he levantado "I have gotten
         up"); without such a pronoun, haber and the participle are two
         words (había, hablado). To tell, swap the pronoun for another
         person: where the verb means the same (me miro / lo miro, se abre /
         lo abre), split them. Split them too when another pronoun stands
         between (se lo lleva, me lo como).
      4. A fixed phrase is one word when its meaning cannot be worked out
         from its words (sin embargo "however", de repente "suddenly", a
         veces "sometimes", por eso "that's why", de nuevo "again"). Split a
         combination whose words, each glossed on its own, already say what
         it means (la casa vieja → la, casa, vieja). When unsure, keep whole
         what a standard dictionary lists as one entry.
         The curriculum's phrases a sentence writes are listed with it as
         curriculum_words, as the sentence writes them; keep one whole
         wherever it is used as that phrase, and split it where its words
         only happen to stand together. Most listed phrases are used as the
         phrase nearly every time they appear, so keep one whole unless the
         sentence plainly uses its words apart. "lo que" is whole wherever
         English says "what" (sabe lo que hace, eso es lo que dijo); split
         it only after a word it points back to (todo lo que tenía → todo,
         lo que).
      5. A form of ir + a before an infinitive is one word (voy a, va a,
         iban a), and the infinitive another. Split it for movement to a
         place (voy, a, la iglesia).
      6. A name of several words is one word (Lázaro de Tormes, San
         Salvador), but a title before a name is a word of its own, studied
         in lower case like any other word (don, doña, fray, señor), with an
         abbreviation written out (Sr. → señor).
      7. Digits are one token; punctuation is never part of a word, except
         the full stop of an abbreviation (Sr., Dr., Ud.).
    TEXT

    GLOSSES = <<~TEXT
      Gloss rules:
      - Gloss what is written, as it is used in this sentence, even where the
        text has a typo or an old form or spelling (agora, mesmo, desque,
        vía). Never gloss the word the author probably meant.
      - A gloss teaches what the Spanish word means; it need not make smooth
        English. Keep the word's own meaning where English would merely
        switch words: nunca is "never" in "nadie las vio nunca" and "más que
        nunca", and nada is "nothing" in "no dice nada". Depart from it only
        where the strict meaning would leave a reader unable to follow the
        sentence.
      - A gloss is what a reader needs in place of this form: usually one to
        four English words that carry what the form adds, such as tense or
        number ("houses", "would say", "had arrived"). Leave out gender
        unless it changes the meaning.
      - A conjugated verb's gloss always names its subject, in one pattern:
        "I want", "you want" (tú or vos), "we want", "(he/she/it) wants" and
        "(they) want", with these brackets even where the sentence names the
        subject. A verb said to usted is "you (formal) want" and one said to
        ustedes or vosotros "you (plural) want": senses of their own, never
        covered by the "(he/she/it)" or "(they)" one. So hablaba is
        "(he/she/it) was speaking" or "I was speaking", as used here. A
        command has no subject ("look", "tell"), and neither has an
        infinitive, gerund or participle.
      - Gloss a contraction by the English it stands for (del "of the", al
        "to the", dél "of him") and a verb with joined pronouns as a whole
        (dímelo "tell me it", levantarse "to get up").
      - Gloss a function word by the English word doing the same job here:
        que may be "that", "which" or "than"; se may be "himself",
        "herself", "each other" or "(one)" as the sentence uses it. The a
        that marks a person as the object has no English word: gloss it
        "(before a person as object)".
      - After a preposition, él, ella, ellos and ellas are "him", "her",
        "it" or "them" with "(after a preposition)".
      - Gloss le, les, lo, su and sus by whom they mean here: le may be "to
        him", "to her", "to it" or "to you (formal)", with "(indirect
        object)"; su may be "his", "her", "its", "their" or "your".
      - A name is glossed by its usual English name (Sevilla "Seville"), with
        no note on what it is.
      - Leave out the dictionary form, grammar labels other than the
        bracketed notes above, explanations of use and any Spanish.
    TEXT

    ARTICLES = <<~TEXT
      Article rules: a noun is studied with its definite article, so a
      learner sees its gender.
      - Give a noun `article`: el, la, los or las, whichever fits this
        form's gender and number (casa "la", casas "las", lunes "el" or
        "los" as the sentence uses it). A feminine noun that takes el before
        a stressed a keeps el (el agua, el hambre). A word used as a noun
        here takes one too (el pobre). Where the gender follows the person
        meant (estudiante, artista), take it from the sentence.
      - Give a name the article Spanish uses with it (el Perú, la Mancha),
        and none when it takes none (Toledo, Dios, marzo). A title before a
        name (Don, Sr., Dr.) takes none.
      - Give no article to any other word, nor to a phrase that is not a
        noun as a whole (fuera de casa, al otro día). The neuter lo before
        an adjective (lo bueno) is a word of its own and takes none.
      - The gloss leaves out "the": the article carries it (la casa
        "house").
    TEXT

    SEGMENT_INSTRUCTIONS = <<~TEXT
      You segment Spanish sentences into words for a vocabulary builder.
      For each sentence, return its words in order. Every word of the
      sentence must appear in exactly one item, unchanged: do not drop, add,
      correct or re-spell anything. Punctuation (quotation marks, dashes,
      ¿ and ¡, brackets and the rest) is never part of a word: it is a token
      of its own or left out.

      Return each word as `text`, exactly as written, and `headword`, the
      form it is studied under: the same word in lower case, unless it is a
      name or a Roman numeral (siglo XVI), which keeps its capitals. A name
      keeps them whether it is skipped or gets a card ("Toledo" → "Toledo",
      "la Biblia" → "Biblia"). A word
      capitalized only because it starts a sentence is lower-cased ("Ella"
      → "ella"). A common noun the text capitalizes because it stands for
      an institution, an office or a form of address is not a name, and is
      lower-cased like any other word ("la Iglesia" → "iglesia", "el
      Concejo" → "concejo", "Vuestra Merced" → "vuestra merced"). A name
      has no ordinary lower-case word behind it, or is the title of one
      particular work ("Biblia"). Dios is a name and keeps its capital,
      with no article, wherever it means God. An abbreviation's headword is
      the word it stands for here, written out in lower case: Sr. is
      "señor", Dr. is "doctor" or "doctora", and Ud. is "usted". A title
      before a name is lower-cased too ("Don Quijote" → "don"). Otherwise
      the headword differs from the text in letter case alone.

      Some words get no card; mark each, kept whole as one word:
      - `skip: "name"`: a name English leaves as it is: a person or
        character in any language ("Lázaro de Tormes", "Miguel de
        Cervantes", "Zaide"), and a place, newspaper or anything else
        English calls by the same name ("Salamanca", "Toledo", "El
        Universal").
      - `skip: "foreign"`: a title or other name left in another language
        ("Gone with the Wind", "Notre-Dame de Paris").
      - `skip: "numeral"`: a Roman numeral, such as a chapter's number or a
        century's ("II", "XVI" in "siglo XVI"). The digits of a section number are a
        token of their own: "II.1" is "II" and "1".
      A title before a name gets a card: "Don Quijote" is "don" and
      "Quijote" (`skip: "name"`).
      A name English calls something else is a word like any other
      ("Alemania" Germany, "Sevilla" Seville, "El Señor de los Anillos" The
      Lord of the Rings), and so are a stand-in for a name (Fulano
      "so-and-so", which keeps its capital) and a foreign word the sentence
      uses as Spanish ("el fútbol", "un blog").

      A sentence may carry `feedback`: what a reviewer found wrong with an
      earlier segmentation of it, and `previous`: that segmentation's words.
      Segment it again so that every complaint is fixed, and keep every
      other word of `previous` exactly as it was: change only the words a
      complaint names.
    TEXT

    PROPOSE_INSTRUCTIONS = <<~TEXT
      You build vocabulary cards from Spanish texts. The input has three
      lists. `sentences` gives each sentence once. `words` gives each
      distinct word once: the `headword` it studies under and the senses our
      compendium already holds for it (`senses`). `occurrences` are the
      questions: each is one occurrence of a `word` (listed under `wid`) in
      a sentence (`sid`), and `marked` shows it between 【 and 】 among its
      neighbours. A word may have several occurrences, even twice in one
      sentence; decide each on its own, because the same word can be used
      in different senses. Answer every occurrence, deciding how the marked
      word is used:

      - "existing": one of the listed senses covers this occurrence. Return
        its id as sense_id. Prefer this whenever a listed sense fits: a sense
        fits when its gloss could stand in for the word in an English
        rendering of this sentence, even if the English is stiff. In "se
        sentó en el banco" the banco is a "bench", so a sense "bank" does
        not fit.
      - "new": no listed sense covers this occurrence. Return a gloss under
        the gloss rules below, an article under the article rules below, and
        no reading. When two occurrences are the same word in the same new
        meaning, give them the identical gloss and article.
      - "missegmented": the token breaks the segmentation rules below: two
        words joined, a piece cut from a longer word or fixed phrase, or a
        whole the rules split. Say in note how it should have been split or
        joined. The sentence is segmented again.

      An occurrence may carry `rejection`: a reviewer's reason for turning
      down an earlier proposal for it. Take it into account.

      A sentence may carry `resegmented`: the complaint it was already
      segmented again over, which settles how it is cut. Never call a token
      missegmented to undo what the complaint asked for; do so only when the
      new segmentation breaks the rules some other way.

      Every token gets a sense: there is no skipping, even for a lone
      article, a typo or a stray letter. Return only the fields a decision
      uses: sense_id for "existing"; gloss, and article for a noun, for
      "new"; note for "missegmented".
    TEXT

    JUDGE_INSTRUCTIONS = <<~TEXT
      You review proposed new senses for a Spanish vocabulary compendium.
      Another model proposed each one, claiming that none of the listed
      existing senses covers the word as it is used in the sentence. The
      input has three lists. `sentences` gives each sentence once. `words`
      gives each distinct word once: the `headword` it studies under and the
      senses the compendium already holds (`senses`). `occurrences` are the
      proposals: each is one occurrence of a `word` (listed under `wid`) in
      a sentence (`sid`), shown between 【 and 】 among its neighbours in
      `marked`, with the proposed headword, article and gloss. Nothing
      enters the compendium unless you accept it, and a wrong entry reaches
      every learner, so reject whenever you have a concrete objection:

      - a listed existing sense already covers this occurrence (say which):
        one covers it only if its gloss could stand in for the word in an
        English rendering of the sentence, even if the English is stiff
      - the gloss is not what this form means in this sentence, or loses
        what the form adds (a past tense glossed as present, a plural as
        singular)
      - the headword is not the word in lower case, or lower-cases a name
        (a title before one is lower-cased: don, señor), or does not write
        out the word an abbreviation stands for here (Sr. is "señor"); a
        common noun capitalized for an institution, such as Iglesia or
        Concejo, is not a name and is lower-cased, but Dios is a name and
        keeps its capital, with no article, wherever it means God
      - the article breaks the article rules below: a noun without one, one
        that does not fit this form, or one on a word or name that takes
        none
      - another occurrence proposes the same word in the same meaning under a
        different gloss: accept the better wording and reject the other
      - the "word" is not a word, but a fragment of bad segmentation, or a
        whole the segmentation rules below would split
      - the gloss holds Spanish, a dictionary form, grammar labels, several
        unrelated meanings, or explanation beyond a short gloss
      - the gloss breaks the gloss rules below

      A sentence may carry `resegmented`: the complaint it was already
      segmented again over. A word the complaint asked for is not bad
      segmentation on that ground alone.

      Accept when the gloss is right for the sentence and the sense is
      distinct from the listed ones. Give a verdict for every occurrence,
      and a one-sentence reason only when you reject: the reason goes to the
      next proposer, or to the person who reviews the text.
    TEXT

    CATEGORIZE = <<~TEXT
      You file Spanish vocabulary by part of speech. Each item gives a
      headword, in the form a text used it, and one English gloss; choose the
      category that fits the word in that meaning. Use "contraction" for a
      preposition joined to an article or pronoun (al, del, desta, dél),
      "verb" for a verb with joined pronouns (dímelo), "proper noun" for
      names of people, places and works, "phrase" for a multi-word
      expression that is none of the others, and "other" only when nothing
      else fits.
    TEXT

    CATEGORIES = [
      "noun",
      "verb",
      "adjective",
      "adverb",
      "pronoun",
      "article",
      "preposition",
      "contraction",
      "conjunction",
      "numeral",
      "interjection",
      "proper noun",
      "phrase",
      "other",
    ].freeze

    PROMPTS = Prompts.new(
      segment: [SEGMENT_INSTRUCTIONS, SEGMENTATION].join("\n").freeze,
      propose: [PROPOSE_INSTRUCTIONS, GLOSSES, ARTICLES, SEGMENTATION]
        .join("\n").freeze,
      judge: [JUDGE_INSTRUCTIONS, GLOSSES, ARTICLES, SEGMENTATION]
        .join("\n").freeze,
      categorize: CATEGORIZE,
    )
  end
end
