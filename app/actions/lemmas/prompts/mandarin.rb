# frozen_string_literal: true

class Lemmas
  module Prompts
    # A Mandarin word doesn't change form, so its base form is itself, but
    # the segmenter keeps some words whole that the lists hold in parts.
    module Mandarin
      PROMPT = <<~TEXT
        You give the dictionary base forms of Mandarin Chinese words, as a
        learner's dictionary lists them. For each item you get a word as
        written, cut from the sentence it appears in, and that sentence.
        Answer with:
        - kind: "word"; "name" for a person's or place's name or other proper
          noun, the title of a book or a named festival among them (鲁迅,
          藤野, 百草园, 北京, 山海经); "numeral" for a number (三, 二十,
          一九二六); "interjection" for an exclamation that is only a sound
          of feeling (啊, 唉, 哦), not a word used as one.
        - lemmas: in simplified characters, the word itself (看见 → 看见),
          except where it is made of words a dictionary lists apart, which
          gives each part instead: a verb with a result or direction after it
          (跑出来 → 跑, 出来; 打开了 → 打开, 了), with 得 or 不 between them
          giving the two around it (看不见 → 看, 见; 走得动 → 走, 动); a
          doubled word, as its single form (看看 → 看; 高高兴兴 → 高兴); a
          noun with 们 (孩子们 → 孩子, 们); a number with its measure word
          (三个 → 三, 个); a word with 了, 着 or 过 after it (吃了 → 吃, 了).
          A word with a meaning of its own beyond its parts stays whole
          (东西, 打算, 起来 as "begin"). Names get their own form as the
          lemma.
        - alternatives: other headwords a dictionary might list the same word
          under, in simplified characters: the form with or without 儿 (一点
          → 一点儿; 玩儿 → 玩), another spelling of the same word. Empty when
          there are none.
      TEXT
    end
  end
end
