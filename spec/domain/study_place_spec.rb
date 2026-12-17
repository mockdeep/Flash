# frozen_string_literal: true

RSpec.describe StudyPlace do
  def seen(sentence, **)
    sense_id = sentence.tokens.first["sense_id"]
    create(:skill_score, sense_id:, view_count: 1, **)
  end

  def seen_first_word(deck)
    deck.snippets.first.sentences.first.tap { seen(it) }
  end

  it "is none for a deck without a text" do
    expect(described_class.new(create(:deck)).page).to be_nil
  end

  it "is none before any word is seen" do
    deck, = two_page_deck

    expect(described_class.new(deck).page).to be_nil
  end

  it "is the page the earliest unseen word first appears on" do
    deck, = two_page_deck
    seen_first_word(deck)

    expect(described_class.new(deck).page).to eq(2)
  end

  it "stays behind an unseen word whatever later words are seen" do
    deck, second = two_page_deck
    seen(second)

    expect(described_class.new(deck).page).to eq(1)
  end

  it "is the last page bringing in a word once every word is seen" do
    deck, second = two_page_deck
    seen_first_word(deck)
    seen(second)

    expect(described_class.new(deck).page).to eq(2)
  end

  it "counts only the learner's own words" do
    deck, second = two_page_deck
    seen(second, user: create(:user))

    expect(described_class.new(deck).page).to be_nil
  end

  it "is none for a text the learner may not read" do
    deck, second = two_page_deck
    deck.word_list.update!(user: create(:user))
    seen(second)

    expect(described_class.new(deck).page).to be_nil
  end

  it "has words unseen before every word is seen" do
    deck, = two_page_deck
    seen_first_word(deck)

    expect(described_class.new(deck)).to be_unseen
  end

  it "has no words unseen once every word is seen" do
    deck, second = two_page_deck
    seen_first_word(deck)
    seen(second)

    expect(described_class.new(deck)).not_to be_unseen
  end

  def with_memory_cache
    original = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    yield
  ensure
    Rails.cache = original
  end

  # The place, worked out once, then again after the second sentence comes
  # to use the first's word.
  def place_after_text_changes
    deck, = two_page_deck
    first = seen_first_word(deck)
    with_memory_cache do
      described_class.new(deck).page
      deck.snippets.first.sentences.last.update!(tokens: first.tokens)
      described_class.new(deck).page
    end
  end

  it "works the pages out again once the text changes" do
    expect(place_after_text_changes).to eq(1)
  end
end
