# frozen_string_literal: true

# Shared behavior for decks over a word_list: one class per language skill
# (Reading, Writing; someday Listening, Speaking). Never instantiated
# directly. Its cards are not rows: each is one entry the list selects (in
# traditional, one spelling of it), read from the compendium and scored by
# the owner's skill_scores, so the study seam is answered by one grouped
# query over the list's memberships.
class LanguageDeck < Deck
  SCRIPTS = ["simplified", "traditional"].freeze
  IN_LIST = CardSenses::IN_ORDER
  ENTRY_COLUMNS = <<~SQL.squish
    entries.*,
    STRING_AGG(#{Sense::SHOWN_GLOSS}, '; ' #{IN_LIST}) AS back,
    ARRAY_AGG(senses.id #{IN_LIST}) AS sense_ids,
    ARRAY_TO_STRING(ARRAY_AGG(senses.id #{IN_LIST}), '-') AS card_id,
    (ARRAY_AGG(card_senses.category #{IN_LIST}))[1] AS category,
    (ARRAY_AGG(card_senses.example_word #{IN_LIST}))[1] AS example_word,
    MIN(COALESCE(skill_scores.correct_streak, 0)) AS correct_streak,
    MIN(COALESCE(skill_scores.view_count, 0)) AS view_count,
    MIN(COALESCE(skill_scores.correct_count, 0)) AS correct_count,
    #{CardSenses::LAST_CORRECT} AS last_correct_at
  SQL
  SCORES_JOIN = <<~SQL.squish
    LEFT JOIN skill_scores ON skill_scores.sense_id = senses.id
      AND skill_scores.user_id = :user_id AND skill_scores.skill = :skill
  SQL
  SIMPLIFIED_FORM = Arel.sql("entries.headword")
  TRADITIONAL_FORM = Arel.sql("COALESCE(senses.traditional, entries.headword)")
  LIST_ORDER = Arel.sql("MIN(card_senses.position)")
  STREAK = Arel.sql("MIN(COALESCE(skill_scores.correct_streak, 0))")
  LAST_CORRECT = Arel.sql(CardSenses::LAST_CORRECT)

  def self.model_name
    Deck.model_name
  end

  delegate :language, :name, to: :word_list

  validates :script, inclusion: { in: SCRIPTS }

  def mandarin? = language == "zh"

  def traditional? = script == "traditional"

  def generates_distractors? = true

  # A card's id is its senses' ids joined, so it finds the card holding them.
  def card(id)
    LanguageCard.new(self, holding(Sense.where(id: id.to_s.split("-"))).take!)
  end

  def answer_options(except: nil, category: nil)
    scope = category ? holding(senses_filed(category)) : rows(entries)
    scope = scope.where.not(card_id: except.id) if except
    scope.pluck(:back, :reading, :form)
  end

  def cards_in_order(limit: nil)
    cards_from(entries.order(LIST_ORDER).limit(limit))
  end

  def reading_pairs(except:)
    rows(entries).where.not(card_id: except.id).pluck(:form, :reading)
  end

  def readings?
    rows(entries.where.not(entries: { reading: [nil, ""] })).exists?
  end

  def hanzi_chars
    @hanzi_chars ||= rows(entries).pluck(:form).join.scan(/\p{Han}/).uniq.join
  end

  def homograph?(card)
    twins = entries.where(shown_form.eq(card.form))
    rows(twins).where.not(card_id: card.id).exists?
  end

  # Backs, readings and forms of the cards holding the given senses as this
  # list shows them now; a sense the list no longer holds is absent.
  def decoy_options(ids)
    holding(Sense.where(id: ids)).pluck(:back, :reading, :form)
  end

  # The member senses of every card whose back reads exactly as the text;
  # a chosen option arrives as text, so this is how a miss finds its senses.
  def sense_ids_shown_as(text)
    candidates = holding(senses_glossed_within(text))
    candidates.where(back: text).pluck(:sense_ids).flatten
  end

  private

  # A guest's deck covers only the first cards in list order.
  def entries
    scope = list_entries
    return scope unless card_limit

    capped = rows(scope.order(LIST_ORDER).limit(card_limit)).select(:id, :form)
    card_key = Arel::Nodes::Grouping.new([Entry.arel_table[:id], shown_form])
    scope.where(Arel::Nodes::In.new(card_key, capped.arel))
  end

  def list_entries
    Entry.joins(:senses).joins(CardSenses.join(word_list_id))
      .joins(self.class.sanitize_sql_array([SCORES_JOIN, { user_id:, skill: }]))
      .where(traditional? ? CardSenses::SPELLED_AS_LISTED : nil)
      .group("entries.id", shown_form)
      .select(ENTRY_COLUMNS, shown_form.as("form"))
  end

  # In traditional, an entry whose meanings are spelled apart (gan "dry" and
  # gan "to concern") makes a card per spelling.
  def shown_form = traditional? ? TRADITIONAL_FORM : SIMPLIFIED_FORM

  def rows(scope) = Entry.from(scope, :entries)

  # The cards holding any of the senses; grouping only their entries spares
  # grouping the whole list.
  def holding(senses)
    scope = entries.where(entries: { id: senses.select(:entry_id) })
    rows(scope).where("entries.sense_ids && ARRAY(?)", senses.select(:id))
  end

  def progress_rows = entries

  # A card waits from the last right answer to its weakest senses, in this
  # deck or another, for as long as its level calls for; practice studies
  # just those cards. The highest level comes first, each level in list
  # order.
  def pool(practice: false, on: Date.current)
    waiting = LAST_CORRECT.gteq(Deck.due_before(STREAK, on:))
    timing = practice ? waiting : waiting.not.or(LAST_CORRECT.eq(nil))
    entries.having(STREAK.lt(finish_streak).and(timing))
      .order(STREAK.desc, LIST_ORDER)
  end

  # A chapter target covers the words its source uses up to that chapter,
  # with their common senses.
  def target_rows
    return entries unless target_snippet

    CardSenses.holding(entries, target_snippet.sense_ids_through)
  end

  def cards_from(scope) = scope.map { |entry| LanguageCard.new(self, entry) }

  def senses_filed(category)
    word_list.senses.where(sense_memberships: { category: })
  end

  def senses_glossed_within(text)
    word_list.senses.where("position(senses.gloss IN ?) > 0", text)
  end
end
