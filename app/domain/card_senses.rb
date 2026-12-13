# frozen_string_literal: true

# The senses a word list's cards are made of, one row per list and sense:
# the senses the list holds (`listed`), with the position that orders a
# card's glosses and the list's category and example word, and then each of
# their words' other senses that a curriculum list holds, so a learner who
# knows a word's common meaning finds it on the card beside the text's. Those
# have no position, so they come after the list's own. Every reading of a
# list's cards (study, progress, heat, the map's gains, Mark Complete and
# Reset Progress) goes through here, so they agree on what a card holds.
module CardSenses
  # The `%<lists>s` named twice is SQL naming the lists, such as a column of
  # an outer query.
  SQL = <<~SQL.squish
    SELECT sense_memberships.word_list_id, sense_memberships.sense_id,
      sense_memberships.position, sense_memberships.category,
      sense_memberships.example_word, TRUE AS listed
    FROM sense_memberships
    WHERE sense_memberships.word_list_id IN (%<lists>s)
    UNION ALL
    SELECT DISTINCT held.word_list_id, common.id, NULL::integer,
      NULL::varchar, NULL::varchar, FALSE
    FROM sense_memberships held
    JOIN senses held_sense ON held_sense.id = held.sense_id
    JOIN senses common ON common.entry_id = held_sense.entry_id
    WHERE held.word_list_id IN (%<lists>s)
      AND EXISTS (
        SELECT 1 FROM sense_memberships curriculum
        JOIN word_lists curriculum_lists
          ON curriculum_lists.id = curriculum.word_list_id
        WHERE curriculum.sense_id = common.id
          AND curriculum_lists.curriculum
      )
      AND NOT EXISTS (
        SELECT 1 FROM sense_memberships own
        WHERE own.word_list_id = held.word_list_id
          AND own.sense_id = common.id
      )
  SQL
  # A card's glosses in order: the list's own, then the common ones in the
  # order they were made.
  IN_ORDER = "ORDER BY card_senses.position, card_senses.sense_id"
  # A card's level is its weakest senses', so it waits from their latest
  # right answer; one of them never answered right leaves it due now. For a
  # query grouping a list's rows by card, joined to the owner's scores.
  LAST_CORRECT = <<~SQL.squish
    (ARRAY_AGG(skill_scores.last_correct_at ORDER BY
      COALESCE(skill_scores.correct_streak, 0),
      skill_scores.last_correct_at DESC NULLS FIRST))[1]
  SQL
  # In traditional, where a word spelled two ways makes a card per spelling,
  # a common sense joins the card spelled as it is, and is left out when the
  # list has none, rather than making a card the text never asks for. For a
  # query over a list's rows joined to their senses and entries.
  SPELLED_AS_LISTED = <<~SQL.squish
    card_senses.listed OR COALESCE(senses.traditional, entries.headword) IN (
      SELECT COALESCE(listed.traditional, entries.headword)
      FROM sense_memberships
      JOIN senses listed ON listed.id = sense_memberships.sense_id
      WHERE sense_memberships.word_list_id = card_senses.word_list_id
        AND listed.entry_id = entries.id
    )
  SQL

  # The rows of the lists `lists` names, as SQL for a FROM or JOIN: a
  # column of an outer query, such as `decks.word_list_id`.
  def self.sql(lists) = format(SQL, lists:)

  # The rows of the lists with these ids.
  def self.for(word_list_ids)
    sql(ApplicationRecord.sanitize_sql_array(["?", word_list_ids]))
  end

  # The rows of the lists with these ids, joined onto a query over senses.
  def self.join(word_list_ids)
    <<~SQL.squish
      JOIN (#{self.for(word_list_ids)}) card_senses
        ON card_senses.sense_id = senses.id
    SQL
  end

  # A query grouping a list's rows by card, cut to the cards holding any of
  # these of the list's own senses, each with its common senses.
  def self.holding(cards, senses)
    used = Sense.arel_table[:id].in(senses.arel)
    cards.where(used.or(Arel.sql("NOT card_senses.listed")))
      .having("BOOL_OR(card_senses.listed)")
  end

  # The senses the cards of the list with this id hold.
  def self.senses(word_list_id)
    Sense.joins(join(word_list_id))
  end
end
