# frozen_string_literal: true

class Study
  # The words of a level in play at once: the first this many in the deck's
  # order.
  WINDOW = 20
  # The words of a batch being learned at once: an unseen word is introduced
  # only while fewer than this many have been seen.
  NEW_WORDS = 5
  READING_LEVEL = 2
  FUZZY_FIND_LEVEL = 3
  # The reading stays multiple choice a level longer than the meaning, since
  # typing it is the harder of the two.
  FUZZY_READING_LEVEL = 4
  # An answer counts toward the day's goal (`counted`) as `Study#counts?`
  # says. Only Music completes rounds. `level` is the level the card was
  # asked at, before the answer moved it; Music has none. `typed` is what was
  # typed at the typed levels, before a match was picked. `gloss` is the
  # card's translation, shown beside the right reading after a reading miss.
  # `introduced` marks a new word's first showing, which scores nothing.
  Result =
    Data.define(
      :card,
      :correct,
      :correct_answer,
      :question,
      :selected_answer,
      :possible_answers,
      :counted,
      :round_completed,
      :reading_passed,
      :practice,
      :level,
      :typed,
      :gloss,
      :introduced,
    ) do
      def initialize(
        counted: false,
        round_completed: false,
        reading_passed: false,
        practice: false,
        **rest
      )
        rest.with_defaults!(
          level: nil,
          typed: nil,
          gloss: nil,
          introduced: false,
        )
        super
      end

      def correct? = correct
      def counted? = counted
      def round_completed? = round_completed
      def reading_passed? = reading_passed
      def practice? = practice
      def introduced? = introduced
    end

  # The word introduced just before this card, for the Read tab to mark seen.
  attr_accessor :deck, :reading_confirmed, :introduced

  def self.for(deck:, exclude_card_id: nil, card_id: nil, practice: false)
    klass = deck.music? ? MusicStudy : self
    klass.new(deck:, exclude_card_id:, card_id:, practice:)
  end

  # A card_id pins the study to that card's translation question - the render
  # that follows a passed reading stage. Practice studies the cards waiting
  # after a right answer, and a right answer there scores nothing.
  def initialize(deck:, exclude_card_id: nil, card_id: nil, practice: false)
    self.deck = deck
    self.reading_confirmed = !card_id.nil?
    @exclude_card_id = exclude_card_id
    @card_id = card_id
    @practice = practice
  end

  # Picked on first use: recording an answer never asks, so it skips the
  # pool query.
  def next_card
    return @next_card if defined?(@next_card)

    @next_card =
      if @card_id
        deck.card(@card_id)
      else
        pick_next_card(exclude_card_id: @exclude_card_id)
      end
  end

  def reading_confirmed? = reading_confirmed

  def practice? = @practice

  # The card's level, which sets how it is asked.
  def level = next_card.correct_streak + 1

  # The highest level's batch, from the first WINDOW words of the pool: the
  # next unseen one, in the pool's order, while fewer than NEW_WORDS have been
  # seen, otherwise a seen one at random.
  def pick_next_card(exclude_card_id:)
    pool = batch(deck.study_pool(limit: WINDOW, practice: practice?))
    fresh = pool.reject { |card| card.id.to_s == exclude_card_id.to_s }
    unseen, seen = fresh.partition { |card| card.view_count.zero? }
    return unseen.first if unseen.any? && seen_count(pool) < NEW_WORDS

    seen.sample || unseen.first || pool.sample
  end

  # A new word never seen is shown with its answer before it is asked.
  def introducing?
    next_card.correct_streak.zero? && next_card.view_count.zero?
  end

  def presentation_mode
    if introducing?
      :intro
    elsif reading_stage?
      level >= FUZZY_READING_LEVEL ? :fuzzy_reading : :reading
    elsif fuzzy_find?
      :fuzzy_find
    else
      :multiple_choice
    end
  end

  def prompt_reading
    return if reading_stage?
    return next_card.reading if reading_confirmed?

    next_card.reading if next_card.homograph? && next_card.example_word.blank?
  end

  def record_answer(params)
    permitted =
      params
        .expect(
          answer: [:card_id, :answer, :stage, :typed, { possible_answers: [] }],
        )
    answer = permitted.to_h.symbolize_keys
    stage = answer.delete(:stage)
    # "I don't know" sends the typed-answer form with nothing picked.
    answer[:answer] = answer[:answer].presence
    answer[:possible_answers] = Array(answer[:possible_answers]).compact_blank
    case stage
    when "intro" then answer_intro(card_id: answer[:card_id])
    when "reading" then answer_reading(**answer)
    else answer_card(**answer)
    end
  end

  def possible_answers
    return [] if next_card.nil?

    case presentation_mode
    when :fuzzy_find then fuzzy_answers
    when :fuzzy_reading then fuzzy_reading_answers
    when :reading then reading_answers
    when :intro then [next_card.back]
    else multiple_choice.map(&:first)
    end
  end

  # Before the reading is tested, each option shows the reading of the word
  # it translates, so a new word's sound comes with its meaning. Not when the
  # question shows its own reading, which would point at the right option.
  def option_readings
    return {} if level >= READING_LEVEL || prompt_reading
    return { next_card.back => next_card.reading } if introducing?

    multiple_choice.to_h
  end

  # Seeing a new word with its answer counts as a view, and as a card studied
  # where those count.
  def answer_intro(card_id:)
    card = deck.card(card_id)
    card.record_view!
    Result.new(
      card:,
      correct: true,
      correct_answer: card.back,
      question: card.front,
      selected_answer: card.back,
      possible_answers: [card.back],
      counted: counts?(false),
      practice: practice?,
      level: card.correct_streak + 1,
      introduced: true,
    )
  end

  # The reading stage gates the translation question but never scores it: a
  # pass writes nothing (answer_card does the bookkeeping), a miss resets the
  # streak without recording a translation distractor. Only a miss can count
  # as a card studied: a passed card counts with its translation.
  def answer_reading(card_id:, answer:, possible_answers: [], typed: nil)
    card = deck.card(card_id)
    level = card.correct_streak + 1
    correct = card.reading == answer
    card.record_miss! unless correct
    Result.new(
      card:,
      correct:,
      counted: !correct && counts?(false),
      correct_answer: card.reading,
      question: card.front,
      selected_answer: answer,
      possible_answers: [*possible_answers, card.reading].uniq,
      reading_passed: correct,
      practice: practice?,
      level:,
      typed:,
      gloss: card.back,
    )
  end

  def answer_card(card_id:, answer:, possible_answers: [], typed: nil)
    card = deck.card(card_id)
    level = card.correct_streak + 1
    result_answers = [*possible_answers, card.back].uniq
    if card.back == answer
      card.record_correct! unless practice?
      Result.new(
        card:,
        correct: true,
        correct_answer: card.back,
        question: card.front,
        selected_answer: answer,
        possible_answers: result_answers,
        counted: counts?(true),
        practice: practice?,
        level:,
        typed:,
      )
    else
      card.record_miss!(answer)
      Result.new(
        card:,
        correct: false,
        correct_answer: card.back,
        question: card.front,
        selected_answer: answer,
        possible_answers: result_answers,
        counted: counts?(false),
        practice: practice?,
        level:,
        typed:,
      )
    end
  end

  private

  # Practice counts only where every card studied does.
  def counts?(correct) = deck.counts_attempts? || (correct && !practice?)

  def batch(pool)
    pool.select { it.correct_streak == pool.first.correct_streak }
  end

  def seen_count(pool) = pool.count { |card| card.view_count.positive? }

  def fuzzy_find? = level >= FUZZY_FIND_LEVEL

  def reading_stage?
    !reading_confirmed &&
      next_card.reading.present? &&
      level >= READING_LEVEL
  end

  # Decoys come from the siblings whose front character count is closest to
  # the prompt's (random tiebreak): a learner predicts the phoneme count from
  # the prompt, so a wrong-count option is a free elimination. Two slots
  # prefer same-count siblings sharing the prompt's first or last character -
  # those can't be eliminated by knowing that one character's reading.
  def reading_answers
    front = next_card.front
    pool = sibling_pool(next_card.reading)
    anchored = shared_character_decoys(pool, front)
    fillers = count_ranked(pool, front).map(&:last).uniq - anchored
    decoys = [*anchored, *fillers].first(4)
    [*decoys, next_card.reading].shuffle
  end

  # A slot takes a random sibling that shares its end character and matches
  # the prompt's character count exactly, so it blends in with the
  # count-matched fillers. (A single-character prompt can never anchor: a
  # same-count sibling sharing its character would be the prompt itself.)
  def shared_character_decoys(pool, front)
    peers = pool.select { |text, _| text.length == front.length }
    slots = [
      peers.select { |text, _| text.start_with?(front.chars.first) },
      peers.select { |text, _| text.end_with?(front.chars.last) },
    ]
    slots.filter_map { |pairs| pairs.sample&.last }.uniq
  end

  def count_ranked(pairs, front)
    pairs.sort_by { |text, _| [(text.length - front.length).abs, rand] }
  end

  def sibling_pool(correct)
    deck.reading_pairs(except: next_card).select do |text, reading|
      reading.present? && reading != correct && text != next_card.front
    end
  end

  # The options as [back, reading] pairs, the reading kept with the back it
  # came with, since two words in a list can share a back.
  def multiple_choice
    @multiple_choice ||= multiple_choice_options.map { it.first(2) }
  end

  def multiple_choice_options
    options = [[next_card.back, next_card.reading]]
    options += count_matched? ? count_matched_decoys(options) : decoys(options)
    options.shuffle
  end

  def decoys(shown)
    own = pick(next_card.decoys.shuffle, shown, 4)
    return own unless deck.generates_distractors?

    own + category_decoys(shown + own)
  end

  # Options showing readings let a learner count a decoy's syllables against
  # the prompt's characters, so decoys closest in count come first, then the
  # card's own, its category's and the rest.
  def count_matched?
    next_card.reading.present? && level < READING_LEVEL
  end

  def count_matched_decoys(shown)
    ranked = ranked_decoys.sort_by { it.first(3) }.map(&:last)
    pick(ranked, shown, 4)
  end

  def ranked_decoys
    decoy_tiers.each_with_index.flat_map do |options, tier|
      options.map { [count_gap(it), tier, rand, it] }
    end
  end

  def decoy_tiers
    own = [next_card.decoys]
    return own unless deck.generates_distractors?

    [*own, sibling_options(next_card.category), sibling_options]
  end

  # A decoy with no front, preset or remembered, shows no reading to count.
  def count_gap((_, _, front))
    front ? (front.length - next_card.front.length).abs : 0
  end

  # Each sibling lookup reads the whole list, so it runs only while slots
  # remain open. `shown` holds the answer and the decoys picked so far.
  def category_decoys(shown)
    slots = 5 - shown.length
    return [] unless slots.positive?

    same = pick(sibling_options(next_card.category).shuffle, shown, slots)
    return same if same.length == slots

    same + pick(sibling_options.shuffle, shown + same, slots - same.length)
  end

  # Up to `count` options, in the order given, whose backs share no gloss with
  # one another or with those already shown: a decoy sharing one with the
  # answer ("absurd" against "absurd; dissipated") would be a second right
  # answer, and two sharing one ("to the" and "to the; at the") would blur
  # together.
  def pick(options, shown, count)
    taken = shown.flat_map { |back, _| glosses(back) }
    options.each_with_object([]) do |option, kept|
      break kept if kept.length == count
      next if glosses(option.first).intersect?(taken)

      kept << option
      taken.concat(glosses(option.first))
    end
  end

  def glosses(back) = back.split(Card::SEPARATOR)

  def sibling_options(category = nil)
    deck.answer_options(except: next_card, category:)
  end

  # Every back in the deck but those sharing a gloss with the answer, which
  # would be a second right answer, as in multiple choice.
  def fuzzy_answers
    answer = next_card.back
    taken = glosses(answer)
    deck.answer_options.map(&:first).uniq.reject do |back|
      back != answer && glosses(back).intersect?(taken)
    end
  end

  def fuzzy_reading_answers
    [*sibling_pool(next_card.reading).map(&:last), next_card.reading].uniq
  end
end
