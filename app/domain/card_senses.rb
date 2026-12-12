# frozen_string_literal: true

# The senses a word list's cards are made of, one row per list and sense,
# with the position that orders a card's glosses and the list's category and
# example word. Every reading of a list's cards (study, progress, heat, the
# map's gains, Mark Complete and Reset Progress) goes through here, so they
# agree on what a card holds.
module CardSenses
  COLUMNS = <<~SQL.squish
    sense_memberships.word_list_id, sense_memberships.sense_id,
    sense_memberships.position, sense_memberships.category,
    sense_memberships.example_word
  SQL

  # The rows of the lists `lists` names, as SQL for a FROM or JOIN: a
  # column of an outer query, such as `decks.word_list_id`.
  def self.sql(lists)
    <<~SQL.squish
      SELECT #{COLUMNS} FROM sense_memberships
      WHERE sense_memberships.word_list_id IN (#{lists})
    SQL
  end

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

  # The senses the cards of the list with this id hold.
  def self.senses(word_list_id)
    Sense.joins(join(word_list_id))
  end
end
