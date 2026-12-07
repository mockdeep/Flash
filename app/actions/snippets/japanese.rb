# frozen_string_literal: true

module Snippets
  # The prompts for processing Japanese text. Only segmenting so far, which
  # the backbone check uses; the steps that give words senses come later.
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
        reader meets it: 食べました, 食べなかった, 食べています,
        食べてしまった, 食べたい, 食べさせられませんでした, 歩き出した,
        行ける, 高かった, 高くない, 好さそう.
      - A noun used with する is the noun and a form of する: 結婚した →
        結婚 + した. Keep a verb whole where する is fused to a single kanji
        or the noun isn't used alone (愛する, 感じる).
      - A な adjective is the word without な, and な or に is a word of its
        own: 静かな → 静か + な. です, だ and their forms are words of
        their own: 学生でした → 学生 + でした; 静かだった → 静か + だった.
      - Particles are words of their own (は, が, を, に, で, と, の, も,
        から, まで, より, へ, か, よ, ね), and so is a quoting という or
        って.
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

    # A word's reading keeps the word's own kana as written and gives each
    # run of kanji a reading in hiragana.
    READING_FITS =
      lambda do |text, reading|
        pattern =
          text.scan(/\p{Han}+|./).map do |piece|
            piece.match?(/\p{Han}/) ? "\\p{Hiragana}+" : Regexp.escape(piece)
          end
        reading.match?(/\A#{pattern.join}\z/)
      end

    PROMPTS = Prompts.new(
      segment: [SEGMENT_INSTRUCTIONS, SEGMENTATION].join("\n").freeze,
      propose: nil,
      judge: nil,
      categorize: nil,
    )
  end
end
