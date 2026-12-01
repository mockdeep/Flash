# frozen_string_literal: true

# A snippet's place in the pipeline, kept so pages showing its text don't
# load every sentence to work it out. A push refuses a snippet in progress,
# so in production one with a segmented sentence is finished.
class AddStatusToSnippets < ActiveRecord::Migration[8.1]
  STATUSES = ["new", "processing", "review", "finished"].freeze

  def up
    add_column(:snippets, :status, :string)
    # A few hundred rows, so the update and the checks don't hold locks long.
    safety_assured do
      execute(<<~SQL.squish)
        UPDATE snippets SET status = CASE
          WHEN EXISTS (
            SELECT 1 FROM snippet_sentences
            WHERE snippet_sentences.snippet_id = snippets.id
              AND snippet_sentences.tokens <> '[]'::jsonb
          ) THEN 'finished'
          ELSE 'new'
        END
      SQL
      change_column_null(:snippets, :status, false)
      add_check_constraint(
        :snippets,
        "status IN (#{STATUSES.map { "'#{it}'" }.join(", ")})",
        name: "snippets_status",
      )
    end
  end

  def down
    remove_column(:snippets, :status)
  end
end
