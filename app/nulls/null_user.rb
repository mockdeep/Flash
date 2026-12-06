# frozen_string_literal: true

class NullUser
  def id = nil

  def username = nil

  def decks = Deck.none

  def word_lists = WordList.none

  def source_readers = SourceReader.none

  def time_zone = "UTC"

  def authenticate(_password)
    false
  end

  def presence; end

  def logged_in?
    false
  end

  def admin?
    false
  end

  def guest?
    false
  end

  def member?
    false
  end

  def supporter?
    false
  end

  def destroy!; end
end
