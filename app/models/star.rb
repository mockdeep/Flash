# frozen_string_literal: true

# A word a user wants to look into later: a headword in a language, so it
# covers every reading and meaning the compendium has for it.
class Star < ApplicationRecord
  belongs_to :user

  validates :user, :headword, presence: true
  validates :language, inclusion: { in: WordList::LANGUAGES.keys }
  validates :headword, uniqueness: { scope: [:user_id, :language] }
end
