# frozen_string_literal: true

module ReadingMap
  # What studying one list would gain a learner in another: the other
  # list's words they don't yet know in full that the first list teaches,
  # which is every sense the other holds for the word. Counted in entries,
  # as heat is, and worked out for many pairs of lists in one query.
  Gains = Data.define(:total, :words)

  class Gains
    LISTS = "SELECT from_id FROM pairs UNION SELECT to_id FROM pairs"
    # A list is on many pairs, so each one's senses are gathered once, in
    # `held`, and the pairs matched up from there.
    SQL = <<~SQL.squish
      WITH pairs(from_id, to_id) AS (VALUES %<pairs>s),
      held AS MATERIALIZED (
        SELECT card_senses.word_list_id, card_senses.sense_id,
          senses.entry_id,
          COALESCE(skill_scores.correct_streak, 0) AS streak
        FROM (#{CardSenses.sql(LISTS)}) card_senses
        JOIN senses ON senses.id = card_senses.sense_id
        LEFT JOIN skill_scores ON skill_scores.sense_id = senses.id
          AND skill_scores.user_id = :user_id
          AND skill_scores.skill = 'reading'
      ),
      entries AS (
        SELECT pairs.from_id, pairs.to_id, MIN(held.streak) AS streak,
          BOOL_AND(taught.sense_id IS NOT NULL) AS taught
        FROM pairs
        JOIN held ON held.word_list_id = pairs.to_id
        LEFT JOIN held taught ON taught.word_list_id = pairs.from_id
          AND taught.sense_id = held.sense_id
        GROUP BY pairs.from_id, pairs.to_id, held.entry_id
      )
      SELECT from_id, to_id, COUNT(*),
        COUNT(*) FILTER (WHERE taught AND streak < :full)
      FROM entries
      GROUP BY from_id, to_id
    SQL

    # Each pair's gains, by the pair: the list studied, then the list
    # gained in. A pair whose second list has no words is left out.
    def self.for(user, pairs)
      return {} if pairs.empty?

      sql = format(SQL, pairs: values(pairs))
      binds = { user_id: user.id, full: Heat::FULL }
      sql = ApplicationRecord.sanitize_sql_array([sql, binds])
      rows = ApplicationRecord.connection.select_rows(sql)

      rows.to_h { |from, to, total, words| [[from, to], new(total:, words:)] }
    end

    # The pairs of ids as rows to select from.
    def self.values(pairs)
      pairs.map { |from, to| "(#{Integer(from)}, #{Integer(to)})" }.join(", ")
    end

    # Rounded down, as heat is.
    def percent = (words * 100) / total
  end
end
