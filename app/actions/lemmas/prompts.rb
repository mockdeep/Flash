# frozen_string_literal: true

class Lemmas
  # The system prompt for each language Lemmas can answer for: what counts
  # as a word's base form there, and what else a list may hold it under.
  module Prompts
    PORTUGUESE = <<~TEXT
      You give the dictionary base form of Brazilian Portuguese words, as a
      learner's dictionary lists them. For each item you get a word form as
      written and the sentence it appears in. Answer with:
      - kind: "word"; "name" for a person's or place's name or other proper
        noun (Itaguaí, Bacamarte, Corão, Rio de Janeiro); "numeral" for a
        Roman numeral; "interjection" for an exclamation that is only a
        sound of feeling (ah, oh, ai, hum), not a word used as one (Deus!).
      - lemmas: the base form(s), lower case: verbs in the infinitive, nouns
        in the singular with no article, adjectives in the masculine
        singular, adverbs as they are. Split contractions into their parts
        (do → de, o; pelo → por, o; num → em, um; dali → de, ali; dele → de,
        ele) and verb + pronoun forms into the verb and the pronoun
        (disse-lhe → dizer, lhe; defendeu-a → defender, a; instalou-se →
        instalar, se). A superlative in -íssimo gives its adjective. A
        diminutive or augmentative gives its own form unless it is just a
        size. A hyphenated compound noun (pobre-diabo) stays whole. Names get
        their own form as the lemma.
      - alternatives: other headwords a dictionary might list the same word
        under, lower case: a feminine-only or plural-only form (grávida,
        juntos), the verb behind a participle used as an adjective (enganado
        → enganar), the feminine noun for a female person (viúva). Empty when
        there are none.
    TEXT

    FILIPINO = <<~TEXT
      You give the dictionary base form of Filipino (Tagalog) words, as a
      learner's dictionary lists them. For each item you get a word form as
      written and the sentence it appears in. Answer with:
      - kind: "word"; "name" for a person's or place's name or other proper
        noun (Juan, Maynila, Pilipinas); "numeral" for a Roman numeral;
        "interjection" for an exclamation that is only a sound of feeling
        (ay, aray, hoy), not a word used as one (Diyos ko!).
      - lemmas: the base form(s), lower case.
        A verb gives its plain form with the same affix and focus, without
        its aspect: kumakain, kakain, kumain → kumain; kinakain, kakainin,
        kinain → kainin; nagluluto, magluluto, nagluto → magluto; binigyan,
        bibigyan → bigyan; ikinuwento → ikuwento; nakikita, makikita, nakita
        → makita; pinakain → pakainin. Never give only the root (kain) for a
        verb, and never change its focus.
        An adjective gives its plain form: a plural (magaganda → maganda) and
        an intensive or comparing form (napakaganda, pinakamaganda,
        kasingganda → maganda). A noun is given as it is.
        Drop a linker joined to the word (magandang → maganda; isang → isa;
        haring → hari; kong → ko; itong → ito; wala nang → wala, na), but keep
        an -ng or -g that belongs to the word (ang, nang, kung, hanggang).
        A piece left by an apostrophe gives the word it stands for (y → ay;
        t → at; hangga → hanggang), and a contraction written as one word
        gives each part (sakin → sa, akin).
        A word that repeats itself (araw-araw, sari-sari) or is hyphenated
        (pag-ibig, mag-aral) stays whole. Names get their own form as the
        lemma.
      - alternatives: other headwords a dictionary might list the same word
        under, lower case: another standard spelling (kaniya → kanya; lalake →
        lalaki), the plain verb behind a form for many doers or a repeated
        act (nagsialis → umalis; nagtakbuhan → tumakbo), and for every verb
        the root it is built on (kumain, kainin → kain; magbigay, bigyan →
        bigay; makarating → dating; lumapit → lapit). Empty when there are
        none.
    TEXT

    # A Japanese word is a verb or adjective with all its endings, so its
    # base forms are the word's own and those of the endings the lists hold
    # as words.
    JAPANESE = <<~TEXT
      You give the dictionary base forms of Japanese words, as a learner's
      dictionary lists them. For each item you get a word as written, cut
      whole from the sentence it appears in (a verb or adjective with all
      its endings), and that sentence. Answer with:
      - kind: "word"; "name" for a person's or place's name or other proper
        noun (杜子春, 洛陽, 東京, 夏目); "numeral" for a number written in
        digits or kanji numerals (三, 二十, 1906); "interjection" for an
        exclamation that is only a sound of feeling (ああ, おや, まあ), not
        a word used as one.
      - lemmas: the word's dictionary form, spelled as the text spells it
        (食べた → 食べる; たべた → たべる; 高かった → 高い), followed by the
        dictionary form of each ending on it that is a word of its own in a
        dictionary, also spelled as the text spells it (飛んで行った → 飛ぶ,
        行く; 飛んでいった → 飛ぶ, いく): させる or せる, られる or れる, たい, がる, そう
        (seems), すぎる, やすい, にくい, and a verb after a て form (いる,
        ある, しまう, おく, みる, くる, いく, あげる, くれる, もらう) or
        after a stem (出す, 始める, 続ける, 終わる). 食べさせられました →
        食べる, させる, られる; 食べています → 食べる, いる; 歩き出した →
        歩く, 出す; 連れて来い → 連れる, 来る. Polite, tense, negative, conditional and volitional
        endings (ます, た, ない, ば, よう) give nothing of their own. A
        verb's "can do" form with no ending to cut off gives its plain verb
        (行ける → 行く; なれる → なる). ください and なさい after a て form
        or a stem give ください and なさい (教えてください → 教える,
        ください). A noun or adverb with らしい or に joined to it gives
        each (人間らしく → 人間, らしい; あまりに → あまり). A compound with
        a meaning of its own stays whole (思い出す, 見つける, いなくなる). A
        word that doesn't change is its own lemma. A form of the copula
        gives だ, or です where it is polite (ではありません → です;
        じゃなかった → だ), but だろう and でしょう give themselves.
      - alternatives: empty.
    TEXT

    BY_LANGUAGE = {
      "zh" => Mandarin::PROMPT,
      "pt" => PORTUGUESE,
      "es" => Spanish::PROMPT,
      "fil" => FILIPINO,
      "ja" => JAPANESE,
    }.freeze
  end
end
