# frozen_string_literal: true

class Lemmas
  module Prompts
    # The lists hold a reflexive verb joined to its pronoun, so a verb used
    # with one is also looked for under that form.
    module Spanish
      PROMPT = <<~TEXT
        You give the dictionary base form of Latin American Spanish words, as
        a learner's dictionary lists them. For each item you get a word form
        as written and the sentence it appears in. Answer with:
        - kind: "word"; "name" for a person's or place's name or other proper
          noun (Lázaro, Salamanca, Toledo, Tormes); "numeral" for a Roman
          numeral; "interjection" for an exclamation that is only a sound of
          feeling (ah, oh, ay, uf), not a word used as one (¡Dios!).
        - lemmas: the base form(s), lower case: verbs in the infinitive, nouns
          in the singular with no article, adjectives in the masculine
          singular, adverbs as they are. Split contractions into their parts
          (al → a, el; del → de, el; desta → de, este; dél → de, él) and a
          verb with joined pronouns into the verb and each pronoun (dímelo →
          decir, me, lo; levantarse → levantar, se; tomalle → tomar, le). An
          old form or spelling gives today's headword (agora → ahora; mesmo →
          mismo; nascido → nacer; vía → ver). A superlative in -ísimo gives
          its adjective. A diminutive or augmentative gives its own form
          unless it is just a size (casita → casa; but bolsillo, ventanilla
          stay). Names get their own form as the lemma.
        - alternatives: other headwords a dictionary might list the same word
          under, lower case: the reflexive verb when the word is or goes with
          its reflexive pronoun (levantarse, se levantó → levantarse; me fui
          → irse), a
          feminine-only or plural-only form (embarazada, gafas), the verb
          behind a participle used as an adjective (cansado → cansar), the
          feminine noun for a female person (amiga, viuda). Empty when there
          are none.
      TEXT
    end
  end
end
