# frozen_string_literal: true

module Snippets
  # The prompts for processing Japanese text. Only segmenting so far, which
  # the backbone check uses; the steps that give words senses come later.
  module Japanese
    SEGMENT_INSTRUCTIONS = <<~TEXT
      You segment Japanese sentences into words for a vocabulary builder,
      under the segmentation rules below. For each sentence, return its
      words in order. Every character of the sentence must appear in
      exactly one word, unchanged: do not drop, add, convert or correct
      characters. Punctuation may be returned as tokens or left out.

      Return each word as `text`, exactly as written, and `headword`, the
      dictionary form it studies under. The headword keeps the text's
      spelling: the same kanji, and kana where the text writes kana
      (たべた → たべる, never 食べる; 眼鏡 stays 眼鏡, めがね stays めがね),
      even for an old or unusual spelling. A word that doesn't conjugate
      is its own headword.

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
      - A verb or adjective keeps its polite, tense, negative and
        conditional endings in one word, studied under its dictionary form:
        食べました, 食べなかった, 食べません, 食べれば, 食べよう → 食べる;
        高かった, 高くない → 高い.
      - Endings that change what happens are words of their own, each
        studied under its dictionary form, carrying the endings after it:
        the causative (させる, せる), the passive or potential (られる,
        れる), wanting (たい), and the endings our lists hold as words:
        がる, そう (seems), すぎる, やすい, にくい. 食べさせられませんでした
        → 食べ (食べる) + させ (させる) + られませんでした (られる);
        行きたかった → 行き (行く) + たかった (たい); 好さそう → 好さ
        (好い) + そう; 食べすぎた → 食べ (食べる) + すぎた (すぎる).
      - A verb's "can do" form with no ending to cut off (行ける, 読める,
        なれる) stays one word, studied under its plain verb: 行けなかった
        → 行く; なれる → なる. A verb that is a word of its own keeps its
        form (見える, 聞こえる, 分かる).
      - A verb's て form stays with the verb, and a verb that follows it is
        a word of its own: いる, ある, しまう, おく, みる, くる, いく,
        あげる, くれる, もらう. 食べている → 食べて (食べる) + いる;
        忘れてしまった → 忘れて (忘れる) + しまった (しまう).
      - A noun used with する is the noun and a form of する: 結婚した →
        結婚 + した (する). Keep a verb whole only where する is fused to a
        single kanji or the noun isn't used alone (愛する, 感じる).
      - A な adjective is the word without な, and な or に is a word of its
        own: 静かな → 静か + な. です, だ and their forms are words of
        their own: 学生でした → 学生 + でした (です); 静かだった → 静か +
        だった (だ).
      - Particles are words of their own (は, が, を, に, で, と, の, も,
        から, まで, より, へ, か, よ, ね).
      - お and ご are words of their own before a word that is used without
        them (お + 名前, ご + 家族), but stay inside a word they are fused to
        (ご飯, お茶, お金, お父さん). A set phrase stays whole (お願いします,
        ありがとう, いただきます).
      - A counter stays with its number only where the pair has a reading
        of its own (一人, 二人, 一日, 二十歳, 一つ). Otherwise the number and
        the counter are words of their own, even where the sound changes:
        三 + 枚, 一 + 匹 (ippiki), 一 + 本 (ippon), 二 + 度, 一 + 軒.
      - Compound nouns a dictionary lists whole stay whole (図書館,
        日本語); a name stays whole (杜子春, 東京), and a title or suffix
        after a name is a word of its own (さん, 様, 君). So is a plural
        suffix: 鬼ども → 鬼 + ども, 子どもたち → 子ども + たち.
    TEXT

    # A word studies under its dictionary form, which keeps the text's
    # kanji, so the segmenter can't swap kana for kanji or the other way.
    KEEPS_KANJI =
      lambda do |text, form|
        form.present? && form.scan(/\p{Han}/) == text.scan(/\p{Han}/)
      end

    PROMPTS = Prompts.new(
      segment: [SEGMENT_INSTRUCTIONS, SEGMENTATION].join("\n").freeze,
      propose: nil,
      judge: nil,
      categorize: nil,
    )
  end
end
