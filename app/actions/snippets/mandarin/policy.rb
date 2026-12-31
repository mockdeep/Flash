# frozen_string_literal: true

module Snippets
  module Mandarin
    # What counts as a card, shared by the prompts that ask about a snippet.
    # Settled against hand-reviewed answer keys; the examples are deliberately
    # not taken from the texts the rules were tested on.
    module Policy
      SEGMENTATION = <<~TEXT
        Segmentation rules. The base rule: split a word into the smallest
        pieces that each carry a natural meaning of their own in this
        sentence, down to single characters where that holds (很多 → 很, 多;
        山洞 → 山, 洞; 大声 → 大, 声). A piece's meaning is natural when an
        ordinary English word or suffix says what that character means (大
        "big", 性 "-ity"), not only a grammatical role ("successfully"), and
        when the character has that meaning in other common words too, not
        one worked backwards from this word (一 "suddenly" in 一拥而上 is
        worked backwards). A reader of a split word sees only its pieces'
        glosses, never the word's own meaning, so the pieces must still
        carry the sentence: 春节 "spring" + "festival" does, but 冬至
        "winter" + "extreme" does not say "winter solstice".
        Keep a word whole when:
        - it is a curriculum (HSK) word. The curriculum words a sentence
          writes are listed with it as curriculum_words; keep one whole
          wherever it is used as that word;
        - its pieces mislead, because their own meanings don't add up to
          the word's (东西 "thing", 金星 "Venus", 轮回 "reincarnation"), it
          borrows a sound (阎王, 兜率宫, 释迦牟尼), or it is a pun (弼马温);
        - it is doubled (看看, 天天, 慢慢, 帮帮忙, 绿油油, 干干净净): the
          doubling changes the meaning in a way the pieces don't show. A
          doubled piece inside an idiom stays one piece (哈哈 · 大 · 笑);
        - it ends in the noun suffix 子, 头 or 儿 (桃子, 石头, 鸟儿), since
          the word, not its root, is what people say. Where 子 or 头 has a
          meaning of its own (太子 "son", 磕头 "head") it splits as usual;
        - it is a two-character literary word whose characters hardly
          occur alone (巍峨, 恢弘).
        A word only counts when it carries its own meaning here: 东西 is
        "thing", but in 东西两边 it is 东 "east" + 西 "west". The fixed
        patterns below apply either way.
        1. Numbers: Arabic digits stay one token. Chinese numerals split into
           single characters (二十五 → 二, 十, 五; 六百多 → 六, 百, 多). A
           numbered set splits like any counted noun (二十八宿 → 二, 十, 八,
           宿), unless its pieces no longer carry the meaning (五行 "the Five
           Elements").
        2. Dates and times split into number and unit (十八世纪 → 十, 八, 世纪;
           2008年 → 2008, 年; 初一 → 初, 一). Era names (贞观, 康熙) are words.
        3. A number and its measure word split (一本 → 一, 本; 五人 → 五, 人),
           unless together they mean more than the number times the unit
           (一个人 where it means "alone", 一个个 "every one of them").
        4. An idiom splits like any phrase, so the reader sees its image
           (天罗地网 → 天, 罗, 地, 网); a piece that is a curriculum word or
           would mislead stays whole inside it. Quotations split the same
           way (学而时习之 → 学, 而, 时, 习, 之).
        5. Personal names stay whole (李白, 孙悟空, 哪吒). Other names and
           titles follow their usual English name. Where English translates
           the pieces, they split like any description, even where a piece
           is literary (花果山 Flower-Fruit Mountain → 花, 果, 山; 太上老君 →
           太, 上, 老, 君; 瑶池 → 瑶, 池). Where English uses the sound, the
           name stays whole (北京 Beijing, 香港 Hong Kong, 四川 Sichuan).
           Where it does both, the part English sounds out is one piece and
           the rest splits (泰山 Mount Tai → 泰, 山; 宋仁宗 → 宋, 仁宗; 客家人
           → 客家, 人). A name English writes as one word stays whole, even
           where its pieces mix sound and translation (康桥 Cambridge; but 康河
           the River Cam → 康, 河).
        6. The grammatical pieces 们, 于 / 於, 之, 中 ("in"), 所, 者 split
           off (出生于 → 出生, 于; 水中 → 水, 中; 老师们 → 老师, 们), and so
           do aspect particles (了, 着 / 著, 过 / 過) and structural
           particles (的, 地, 得) (花了 → 花, 了; 看着 → 看, 着).
        7. A verb's direction or result splits off only when it is literal
           and the second piece is used alone with that meaning (放下 → 放,
           下; 推倒 → 推, 倒; 炒熟 → 炒, 熟; 来到 → 来, 到; 跳出来 → 跳,
           出来). It stays with the verb when it is figurative or only marks
           success (想起, 看出, 记住, 看到), or when its meaning there never
           stands alone (推开, 去掉, 做成, 改为, 建成). Potential forms
           follow the word they come from (看不见 like 看见, 忍不住 like 忍住).
        8. A suffix splits off like 们, glossed by the English suffix or word
           that matches (科学家 → 科学, 家 "-ist"; 可能性 → 可能, 性 "-ity").
        Characters that are not Chinese (kana, Latin letters) are never part
        of a word with Chinese characters, and punctuation is never part of
        a word (《新黑客辞典》 → 《, 新黑客辞典, 》).
      TEXT

      READING = <<~TEXT
        Reading and gloss rules:
        - A reading is pinyin with tone marks and its syllables joined
          (niànshū), capitalised for a name. A sense pronounced like a
          listed one copies its reading exactly.
        - Write the tone changes of 一 and 不 as spoken (不错 búcuò, 一定
          yídìng, 一样 yíyàng). 一 keeps yī when counted on its own, as an
          ordinal, or at the end of a word (第一, 统一). A 一 or 不 that is a
          token of its own reads yī / bù. Never write the third-tone change.
        - 地方 "place" is dìfang; dìfāng is "local, regional".
        - Gloss what is written, as it is used in this sentence, even where
          the text has a typo or a stray character. Never gloss the word the
          author probably meant instead.
        - A gloss is what a reader needs in place of the word: usually one to
          four words, for this one meaning. A function word English has no
          word for is glossed by its job ("possessive particle").
        - A name's gloss never spells out its sound, since the reading
          already shows it. Give what English calls it in everyday use where
          that is not its pinyin (China, Mencius, the United Nations), never
          a name one translator gave a character (Pigsy, Sandy), or else a
          few words saying who or what it is in this text (founder of the Han
          dynasty; headless giant who fought the Yellow Emperor). Then end it
          with one of: (name: "…") giving what its characters mean, where a
          Chinese reader would see a meaning in them (悟空 "awakened to
          emptiness", 中国 "middle kingdom", 香港 "fragrant harbor"); (name:
          sound of "…") for a borrowed name, giving the word it sounds out
          where the gloss doesn't already (哪吒 sound of "Nalakuvara", 新加坡
          sound of "Singapura", but 纽约 New York (name)), and for one part
          sound, part meaning, both (亚洲 sound of "Asia" + "continent"); or
          (name) where it has neither, as with most given names. A full name
          gives the surname's meaning, then the given name's (李白 "plum" +
          "white"). A surname on its own is glossed by the tag alone, with
          "surname" in place of "name" and no word on who bears it, so one
          sense serves everyone with that surname: (surname: "pottery") for 陶,
          giving the character's dictionary meaning wherever it has one,
          however rare (张 "to open", 李 "plum", 姚 "handsome"), and (surname)
          only for one with none.
        - Leave out hanzi, pinyin, cross-references, other meanings,
          explanations of use, customs or grammar, and a literal translation
          alongside the meaning, except a name's.
        - A listed sense fits only if its whole gloss could stand in for the
          word here; one that strings together different meanings (鲁 "rash;
          crude; short name for Shandong") never does, so propose a sense with
          the one meaning needed. Synonyms (杯 "cup; glass") are fine.
        - Prefer a character's core meaning when it still reads (大 "big" in
          大笑, not "loudly"). A suffix split off is glossed by the English
          suffix that matches ("-ness", "-ize", "-ist").
      TEXT

      FUNCTION_WORDS = <<~TEXT
        Function words (particles, prepositions, conjunctions and adverbs) are
        where a listed sense most often looks right and is not. A listed sense
        fits a function word only if it names the role the word plays in this
        sentence: a preposition introducing a place or a time is "in", "at"
        or "during", not a verb meaning "to be located"; an adverb may mean
        "already", "only then" or "mostly" rather than the commonest gloss; a
        conjunction may mark contrast ("as for", "but") rather than sequence
        ("then"); 以 in 以X为Y and its short forms (以X最…, 以X较为…) marks the
        thing taken as Y or singled out: "to take as", not "by means of".
        The same holds for a direction or result word split off after a verb
        (拿起 → 拿, 起; 跑出 → 跑, 出; 写完 → 写, 完): it names what it adds to
        the verb ("up", "out", "finished"), not its meaning as a verb on its
        own ("to rise", "to go out"). Gloss it in plain English, with no
        grammar label ("up", not "up (direction complement)").
        The same holds for pronouns and 一: 他 is "him" as an object and
        "his" before 的, not "he", and 一 right before a verb (一看) is "as
        soon as", not "a bit". 太 … 了 is "too", not "very". 去 or
        来 after the place a verb heads for marks direction ("that way",
        "this way"), not "to go" / "to come".
      TEXT
    end
  end
end
