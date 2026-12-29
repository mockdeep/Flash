---
name: compendium-review
description: Review Chinese, Portuguese, Filipino or Japanese vocabulary in Flash's compendium with the user — walk a processed snippet (unresolved words, new senses, wrong picks), look into and fix any word or sense, finish a snippet, and push the results to production. Use when the user wants to process, review or finish a snippet, check or fix a gloss, reading or sense, split a merged sense, or push compendium changes.
---

# Compendium review

The compendium (entries, senses, word lists, snippets) is edited **locally** and
copied to production by `compendium:push`; production never edits it. Your job
in a review is to find what is wrong, explain it, propose fixes, and apply only
what the user agrees to. AGENTS.md ("Snippet Processing", "Compendium Review",
"Compendium Sync") has the details behind every command here.

## Working with the user

- **The user does not read Mandarin or Japanese, and is learning
  Portuguese.** Explain every finding in English: the word (with its pinyin
  or romaji, for Mandarin and Japanese), the gloss, and why it is wrong or right *in this sentence*.
- **Back each judgment with a reference**, not your own say-so. Mandarin:
  CC-CEDICT (look the word up on mdbg.net) or Wiktionary. Portuguese:
  Wiktionary, Priberam or Michaelis (Michaelis for Brazilian usage).
  Filipino: Wiktionary or tagalog.com, and the UP Diksiyonaryong Filipino
  for accents. Japanese: jisho.org or Wiktionary. Where
  references disagree or the call is a policy question, say so and let the
  user decide.
- **Judge against the language's card rules**, and read them at the start of
  a review: `app/actions/snippets/mandarin/policy.rb` for Mandarin
  (segmentation, readings, function words), the prompts in
  `app/actions/snippets/portuguese.rb` for Portuguese and
  `app/actions/snippets/filipino.rb` for Filipino (segmentation, glosses,
  skips) and `app/actions/snippets/japanese.rb` for Japanese (segmentation,
  readings, glosses).
- **Propose fixes in batches and wait for approval** before running any edit.
  Reading commands (`snippets:review`, `compendium:lookup`) need no approval.
- Keep it brief: a short table of findings beats paragraphs.

## Before a session

1. The local database should match production. If unsure, run
   `bin/rails compendium:pull` (the user must stop the dev server and jobs
   worker first). It refuses while local work is unpushed; never pass
   `FORCE=true` without the user saying so, since it discards that work.
2. Sources and their snippets are added in the app (`/sources`, admin only,
   where a source's language is chosen, and for Mandarin its script: a text
   mixing simplified and traditional stays Simplified), locally or in
   production. One added in production arrives with the next pull.

## Processing

`bin/rails snippets:process` segments and resolves every unprocessed sentence
through the Claude CLI, printing a line per batch. `ID=<id>` keeps it to one
snippet: for a book added whole, process the next snippet only once the last
is finished and pushed, since a processed snippet blocks pushing until it is
finished. It takes a while on a long
text, so run it in the background and report when it finishes. Lines starting
"Re-segmented" name a sentence sent back to the segmenter and why.

## Reviewing a snippet

1. `bin/rails snippets:review ID=<id>` (no `ID`: every unfinished snippet).
   The report gives sentence ids, token indexes and sense ids (`#123`), which
   every edit takes.
   - **A long snippet goes a stretch at a time**: about 100 sentences a
     session, with `FROM=1 TO=100`, then `FROM=101 TO=200` and so on. Each
     sentence is numbered out of the snippet's ("101/412"); at the end of a
     session, tell the user where to pick up. Unresolved and skipped words
     keep to the stretch; created senses cover the whole snippet, so check
     them in the first stretch only.
2. Work through it in this order:
   - **Translations** of the source's title and the snippet's heading, which
     show under them wherever the deck or text is named: suggest English for
     any marked `missing`, short enough for a deck box ("Spring Festival").
     They don't block finishing.
   - **Unresolved** words, with the reason each was left: decide the right
     sense, or whether the sentence was cut wrongly.
   - **Skipped** words, which get no card: in Portuguese, Spanish and
     Filipino, names English leaves as they are, people's or places'
     (`name`), titles or other names left in another language (`foreign`),
     and Roman numerals (`numeral`). In Filipino, `foreign` also
     covers English in its English spelling, and emoticons with letters in
     them are `emoticon`. Check each reason holds.
     Give a wrongly skipped one a sense with `add_sense` or `repoint`, which
     takes the skip off. A name English calls something else (Lisboa
     "Lisbon", Deus "God") gets a card; one that slipped through with a
     gloss that only repeats it should be skipped instead.
   - **Cut differently**: a word the source keeps whole in one sentence and
     cuts into words in another (天上 and 天 + 上), naming this stretch's
     sentences that use the rarer form. Decide which cut the rules want and
     `resegment` the sentences that differ. Some are real differences of
     meaning (东西 "thing" and 东 + 西 "east and west"): leave those.
   - **Curriculum words cut** (Mandarin): an HSK word a sentence writes but
     the cut splits. HSK words stay whole wherever they are used as that
     word, so `resegment` a slip; leave a real difference of meaning (一道
     "a beam of" in 一道金光, 才能 "only then can").
   - **Created** senses: check each new reading and gloss against a reference
     and the policy, and for Mandarin the traditional form in brackets (发
     "hair" is 髮, not 發). Look for twins of an existing sense
     (`compendium:lookup Q=<headword>`).
   - **Matched** words: scan for wrong picks, especially function words
     (在, 的, 了, 就, 才…) and seed senses whose gloss merges two meanings
     (花 "to spend (money, time) / flower"). A pick is right only if its
     gloss could stand in for the word in an English rendering of the
     sentence: 健康 "healthy" is wrong in 人体健康 "human health".
   - **Portuguese**, beyond the above:
     - A word keeps the form the text gives it: *falávamos* is its own entry,
       not *falar*. The headword is the word in lower case, but names and
       titles before them keep their capitals. A title (*D.*, *Sr.*, *Dr.*) is
       its own word with a card, apart from the skipped name.
     - The gloss renders that form, tense and number included ("we were
       speaking", "houses"), with a subject only when the form fixes one:
       *falava* is "was speaking". No dictionary form, grammar labels or
       Portuguese in a gloss.
     - Contractions (*do*, *pelo*, *dele*), verbs with joined pronouns
       (*diga-me*) and fixed phrases whose meaning isn't the sum of their
       words (*de repente*, *por causa de*) are one word. A transparent
       combination is split.
     - Function words take the sense their job here needs: *que* "that" /
       "which" / "than", *se* "if" / "oneself", *a* "the" / "to", and a
       contraction as used (*da* "of the" / "from the").
     - There are no readings: a sense has a gloss alone.
   - **Filipino**, like Portuguese where it isn't said otherwise:
     - A word keeps its affixes and the accents the text writes: *kinakain*
       and *kumain* are their own entries, not *kain*, and *bukás* "open"
       and *búkas* "tomorrow" are two. A headword that drops or adds an
       accent is wrong.
     - A verb's gloss carries its aspect and focus: *kumain* "ate",
       *kumakain* "is eating", *kinain* "was eaten".
     - A word with a joined linker (*isang*), a shortened *at* or *ay*
       (*kaya't*, *siya'y*) or a hyphen (*tuwang-tuwa*, *nag-iisip*) is one
       word. A verb repeated around *nang* (*kain nang kain*) is not: each
       verb is a word, and *nang* is "(again and again)".
     - Markers and particles get cards: an English word where one does the
       job (*sa* "to", *lang* "only"), else a short label in brackets (*ang*
       "(topic marker)", *mga* "(plural)", *po* "(polite)"). *na* takes the
       sense its job needs: "already" (done or changed), "now" (a command,
       a suggestion, someone's turn: *Ako na ang bahala*), "anymore" (after
       *hindi*, *wala*, *huwag*) or "(linker)".
     - Titles (*Don*, *Padre*, *G.* written out as *ginoo*) get cards,
       studied in lower case, as is any word the text capitalises out of
       respect (*hari*, *heneral*); only names, peoples, languages, months,
       days and holidays, and words made from a place's name keep a
       capital; Spanish or Latin left as it is is skipped as `foreign`. A
       common word saying what a named thing is gets a card like a title,
       and the name is skipped: *Bundok Tabor* is *bundok* "mountain" +
       *Tabor*, *Ibong Adarna* is *ibong* "bird" + *Adarna*.
     - A word spelled off the dictionary (*sya*, *Hindeeee*, a typo) studies
       under the standard spelling (*siya*, *hindi*), and a contraction under
       its full form (*sakin* → *sa akin*), with the token left as written.
       Opus sees a spelling until it is settled, and the report's
       **Respelled** section lists the unsettled ones once each. Check that
       list rather than each token; fix a wrong one with
       `Snippets::Review.repoint_spelling(snippet, text, headword, sense)`.
       Finish remembers what stands, so a spelling comes up once.
     - Nouns are glossed singular (*mga* marks the plural), and verbs "is"
       or "was" unless the form marks a plural subject (*nagsialis*).
     - Third-person pronouns (*siya*, *niya*, *kanya*, *nito*, *ito*…) are
       glossed by job and by whom they refer to: "he" / "she" / "it", "by
       him" / "by her" / "by it", "his" / "her" / "its", "him (after sa)"…;
       one said of no one in particular takes the singular they ("they
       (singular)", "their (singular)"…). Processing settles the gender
       chapter by chapter (`Snippets::Referents`); a pronoun it couldn't
       settle is **Unresolved** with the candidates named in its note: pick
       the right sense, making it with `add_sense` if the word lacks it.
     - Scan pronouns after a noun, which should be possessive (*bayad mo*
       "your", *teacher namin* "our"), and verbs after *para*, *sanay*,
       *kaya* or *gusto*, which should read "to ..." (*para tumakas*).
   - **Japanese**, like Portuguese in keeping the text's form:
     - A word is studied as written: a verb or adjective with every ending
       it carries is one word (食べました, 食べなかった, 歩き出した), never
       its dictionary form. A helping verb after a te-form is a word of its
       own (食べて + います, 走って + 行きました, 入れて + くれる), but a
       set phrase stays whole (行ったり来たり, かどうか), and so does an
       expression whose meaning isn't the sum of its words (気がついて).
       ても is an ending, so なっても and あっても are one word. Particles,
       です and だ are words of their own, except a sentence-opening
       ですから or だから "so", and a name keeps a title that is part of it
       (閻魔大王).
     - The gloss renders the form with no subject: 食べた "ate", 食べました
       "ate (polite)", 食べろ "eat! (rough)". A te-form ends in "…" (食べて
       "eating…"), and a helping verb is glossed by what it adds (います
       "(ongoing) (polite)", しまった "(completely / regrettably)", くれる
       "(as a favor to me)"; いる is "(in a state)" in 知っている,
       結婚している). A ます or です form is marked "(polite)". The plain
       dictionary form takes the list's sense (食べる "to eat"). A
       conditional stays active (使えば "if spending", not "if spent"), a
       causative says who acts (作らせた "had (them) make"), and a たり
       form ends in ", etc." (切られたり "being cut, etc.").
     - The reading is romaji as written, as the level lists write it:
       macrons for long vowels (Tōkyō, ōkii), ii and ei as written (oishii,
       sensei), n' before a vowel (kon'ya), particles wa, o and e, a set
       phrase joined (onegaishimasu), a particle phrase spaced (to iu).
     - Each word also has a kana reading, shown as furigana over its kanji
       on the Read tab. Processing checks it fits the word; still read it
       where a word has more than one reading (今日 きょう or こんにち).
     - Prefer a list word's sense over a near-twin (の "'s, of" for every
       noun-linking の, not a new "of" or "(links number to noun)"), keep
       one sense for one phrase across a text (一番の "number one"), and
       check picks against the story's setting (車 is a cart in old China,
       not a car; 金 is gold, *kin*, where it was dug up).
3. Propose the fixes; apply the approved ones (see Edits); run the report again.
4. When nothing is unresolved, finish it:
   `bin/rails runner 'Snippets::Finish.call(Snippet.find(<id>))'`. It strips
   the working keys, adds the snippet's senses to its list and categorizes
   them. It refuses, naming the words, while any word that isn't skipped lacks
   a sense.
5. The report ends with **unused senses** (no list holds them, no token points
   at them), usually leftovers from re-segmenting. Propose removing them.

## Reviewing any word

`bin/rails compendium:lookup Q=<headword>` (or `Q=<english>`; it matches headwords
and searches glosses; add `IN=<code>` for another language, `IN=pt` for Portuguese) shows each sense with its id, the lists that hold it and their category there,
and how many snippet sentences use it. Fix what is wrong with the edits below.

**Splitting a merged sense** (花 "to spend / flower"): `revise` it down to one
meaning, `add` the other, `attach` the new sense to the lists it belongs in, and
`repoint` any snippet tokens that mean the new one. Learners keep their progress
on the narrowed sense; mention that to the user.

## Edits

Run each through `bin/rails runner '…'`; group a batch in one runner call.

Token edits (`Snippets::Review`), on a processed snippet:

```ruby
sentence = SnippetSentence.find(12)
Snippets::Review.repoint(sentence, 3, Sense.find(456))       # an existing sense
Snippets::Review.add_sense(sentence, 3, reading: "huā", gloss: "to spend")
Snippets::Review.add_sense(sentence, 5, reading: nil, gloss: "we were speaking") # Portuguese
Snippets::Review.resegment(sentence, "花了 is 花 + 了")        # re-cut; changed tokens re-resolved
```

Translations, by the ids the report gives:

```ruby
Source.find(3).update!(title_translation: "Spring Festival")
Snippet.find(6).update!(heading_translation: "Customs")
```

Sense edits (`Compendium::Edit`), on any sense:

```ruby
Compendium::Edit.add(language: "zh", headword: "花", reading: "huā", gloss: "to spend")
Compendium::Edit.add(language: "pt", headword: "casas", reading: nil, gloss: "houses")
Compendium::Edit.revise(Sense.find(456), gloss: "flower")     # or reading: "…"
Compendium::Edit.revise(Sense.find(456), traditional: "乾")    # a Mandarin sense's traditional form
Compendium::Edit.revise(Sense.find(456), bare_gloss: true)    # a noun English says without "the"
Compendium::Edit.remove(Sense.find(789))                      # refused if in use
Compendium::Edit.attach(Sense.find(456), WordList.find(3), category: "verb")
Compendium::Edit.detach(Sense.find(456), WordList.find(3))
```

- A token's index counts every token, punctuation included, from 0.
- `add`, `add_sense` and `revise(reading:)` match an entry on the reading's
  letters, so 'kě’ài' and "kě'ài" are the same entry.
- A Mandarin sense made with `add` has no traditional form: give it one with
  `revise(sense, traditional:)`. `add_sense` takes the token's.
- A noun's gloss is stored without "the", and learners see "the" before
  it (*la casa* "the house"). Where English says the noun bare (*el lunes*
  "Monday", a language, a sport, a meal), mark the sense `bare_gloss: true`.
- Each traditional spelling of a meaning is a sense of its own (想像 and 想象
  "imagination"); don't merge senses that differ only in traditional form.
  Finish puts a traditional source's spellings on its senses.
- `remove` refuses while a token, list or learner uses the sense; read the
  refusal back to the user rather than working around it.
- Never clear out a language's entries wholesale: the compendium holds seed
  lists (such as "Portuguese (Brazilian) A1") alongside what snippets
  created. Remove only senses `snippets:review` lists as unused.

## Pushing

1. `bin/rails compendium:push` is a **dry run**: it reports adds, updates and
   deletes per table, then the learner data the deletes would take
   (`skill_scores lost`, `sense_distractors lost`). Local copies hold no learner
   data, so this is the only place that cost shows. Read it back to the user.
2. It refuses while any snippet is in progress, if production changed since the
   pull, if migrations differ, or if `COMPENDIUM_USERNAME` is not set in
   `.env.local`. Explain the refusal; do not work around it.
3. Only on the user's explicit go-ahead: `DRY_RUN=false bin/rails
   compendium:push`.
