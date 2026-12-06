# frozen_string_literal: true

# How much of a word list a learner knows, counting the list's entries the
# way a deck's cards do. An entry takes the weakest of the learner's
# reading streaks on the senses the list holds for it, up to FULL: a quarter
# of a word at a streak of 1, a whole word at 4 or more. Words learned in
# any deck count.
Heat = Data.define(:total, :steps, :learned)

class Heat
  FULL = Deck::LEVELS
  SCORES_JOIN = <<~SQL.squish
    LEFT JOIN skill_scores ON skill_scores.sense_id = senses.id
      AND skill_scores.user_id = ? AND skill_scores.skill = 'reading'
  SQL
  ENTRY_COLUMNS = <<~SQL.squish
    sense_memberships.word_list_id,
    LEAST(MIN(COALESCE(skill_scores.correct_streak, 0)), #{FULL}) AS streak
  SQL

  # A list's entries, their streaks added up, and those known in full.
  COUNTS = [
    Arel.sql("COUNT(*)"),
    Arel.sql("SUM(streak)"),
    Arel.sql("COUNT(*) FILTER (WHERE streak >= #{FULL})"),
  ].freeze

  # Each list's heat by its id, from one query; a list with no words has
  # none.
  def self.for(user, word_list_ids)
    counts = SenseMembership.from(entries(user, word_list_ids), :entries)
      .group(:word_list_id)
      .pluck(:word_list_id, *COUNTS)

    counts.to_h do |id, total, steps, learned|
      [id, new(total:, steps:, learned:)]
    end
  end

  # A deck's heat from its progress counts, which group its list's entries
  # by the owner's streaks the same way, so a page that loads them
  # (`Deck.with_progress`) needs no second query. Level N is a streak of
  # N - 1, and a finished entry counts in full.
  def self.of(deck)
    total = deck.cards_count
    return if total.zero?

    learned = deck.done_count
    climbed = (1..Deck::LEVELS).sum { (it - 1) * deck.level_count(it) }
    new(total:, steps: climbed + (learned * FULL), learned:)
  end

  def self.entries(user, word_list_ids)
    scores = SenseMembership.sanitize_sql_array([SCORES_JOIN, user.id])

    SenseMembership.joins(:sense).joins(scores)
      .where(word_list_id: word_list_ids)
      .group(:word_list_id, "senses.entry_id")
      .select(ENTRY_COLUMNS)
  end

  def initialize(learned: 0, **) = super

  def known = steps.fdiv(FULL)

  # Words not yet known in full: the cards still to learn.
  def new_words = total - learned

  # Rounded down, so only a list known in full reads 100.
  def percent = (steps * 100) / (total * FULL)
end
