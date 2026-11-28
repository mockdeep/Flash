# frozen_string_literal: true

# A learner's starred words in a language, newest first: each headword with
# its entries (every reading and article of it), and for each sense up to
# EXAMPLES sentences from the texts the learner may read, oldest text
# first. A headword the compendium no longer has is left out.
class StarredWords
  EXAMPLES = 3

  Word =
    Data.define(:star, :entries) do
      delegate :headword, to: :star
    end

  # Each sense's first sentences, from one query: every sense looks up its
  # own through the tokens index.
  EXAMPLES_SQL = <<~SQL.squish
    SELECT picked.* FROM unnest(ARRAY[:sense_ids]::bigint[]) AS sense(id)
    CROSS JOIN LATERAL (
      SELECT snippet_sentences.*, sense.id AS example_sense_id
      FROM snippet_sentences
      WHERE snippet_sentences.source_id IN (:source_ids)
        AND snippet_sentences.tokens @>
          jsonb_build_array(jsonb_build_object('sense_id', sense.id))
      ORDER BY snippet_sentences.source_id,
        snippet_sentences.snippet_id NULLS FIRST,
        snippet_sentences.position
      LIMIT :limit
    ) AS picked
  SQL

  attr_reader :user, :language

  def initialize(user:, language:)
    @user = user
    @language = language
  end

  def words
    @words ||=
      stars.filter_map do |star|
        entries = entries_by_headword[star.headword]
        Word.new(star:, entries:) if entries
      end
  end

  def examples(sense) = examples_by_sense.fetch(sense.id, [])

  private

  def stars = user.stars.where(language:).order(created_at: :desc, id: :desc)

  def entries_by_headword
    @entries_by_headword ||=
      Entry.where(language:, headword: stars.select(:headword))
        .order(:id).group_by(&:headword)
  end

  def examples_by_sense
    @examples_by_sense ||= find_examples.group_by(&:example_sense_id)
  end

  def find_examples
    sense_ids = entries_by_headword.values.flatten.flat_map(&:sense_ids)
    source_ids = readable_sources.ids
    return [] if sense_ids.empty? || source_ids.empty?

    SnippetSentence.find_by_sql(
      [EXAMPLES_SQL, { sense_ids:, source_ids:, limit: EXAMPLES }],
    )
  end

  def readable_sources
    Source.readable_by(user).where(word_list: WordList.where(language:))
  end
end
