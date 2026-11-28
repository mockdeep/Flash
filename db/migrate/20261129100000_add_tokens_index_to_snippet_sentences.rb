# frozen_string_literal: true

# The starred words page finds a sense's sentences by their tokens, which
# without an index reads every sentence.
class AddTokensIndexToSnippetSentences < ActiveRecord::Migration[8.1]
  def change
    add_index(
      :snippet_sentences,
      :tokens,
      using: :gin,
      opclass: :jsonb_path_ops,
    )
  end
end
