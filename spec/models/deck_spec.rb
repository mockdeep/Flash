# frozen_string_literal: true

RSpec.describe Deck do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to have_many(:cards).dependent(:delete_all) }
  it { is_expected.to have_many(:study_days).dependent(:delete_all) }
  it { is_expected.to have_one(:source).through(:word_list) }
  it { is_expected.to have_many(:snippets).through(:source) }

  def flat_deck_attributes
    {
      name: "T",
      user: build(:user),
      study_goal: 1,
      distractor_pool: "category",
    }
  end

  describe "#word_list" do
    it "is not required for a flat-card deck" do
      deck = BasicDeck.new(flat_deck_attributes)

      expect(deck.valid?).to be(true)
    end

    it "is required for a language deck" do
      deck = ReadingDeck.new(user: build(:user), study_goal: 1)

      deck.valid?

      expect(deck.errors[:word_list]).to be_present
    end

    it "must be absent for a flat-card deck" do
      deck = BasicDeck.new(
        **flat_deck_attributes, word_list: create(:word_list),
      )

      deck.valid?

      expect(deck.errors[:word_list]).to be_present
    end

    def deck_sharing(existing, user:)
      build(:reading_deck, word_list: existing.word_list, user:)
    end

    # Copies reference the source word_list, so adding the same catalog deck
    # twice would otherwise leave a user with two identical decks.
    it "rejects a second deck over the same word_list for one user" do
      existing = create(:reading_deck)
      deck = deck_sharing(existing, user: existing.user)

      deck.valid?

      expect(deck.errors[:base])
        .to include("This deck is already in your decks")
    end

    it "may cover a source's whole word_list" do
      source = create(:source)

      expect(build(:reading_deck, word_list: source.word_list)).to be_valid
    end

    it "allows another user a deck over the same word_list" do
      existing = create(:reading_deck)

      expect(deck_sharing(existing, user: create(:user)).valid?).to be(true)
    end
  end

  describe "#name" do
    it "is required for a flat-card deck" do
      deck = build(:deck, name: "")
      deck.valid?

      expect(deck.errors[:name]).to include("can't be blank")
    end

    it "must be unique among the user's decks" do
      existing = create(:deck, name: "Mine")
      deck = build(:deck, name: "Mine", user: existing.user)

      deck.valid?

      expect(deck.errors[:name]).to include("has already been taken")
    end
  end

  describe "#study_goal" do
    it "validates numericality" do
      expect(described_class.new)
        .to validate_numericality_of(:study_goal)
        .only_integer
        .is_greater_than_or_equal_to(1)
    end
  end

  def target_attributes
    { goal_mode: "target", target_date: Date.current }
  end

  describe "#goal_mode" do
    it "defaults to session" do
      expect(described_class.new.goal_mode).to eq("session")
    end

    it "validates inclusion" do
      expect(described_class.new)
        .to validate_inclusion_of(:goal_mode).in_array(Deck::GOAL_MODES)
    end

    it "clears the target outside target mode" do
      deck = create(:deck, **target_attributes)

      expect { deck.update!(goal_mode: "session") }
        .to change_record(deck, :target_date).to(nil)
    end
  end

  describe "#target_date" do
    it "is required in target mode" do
      expect(described_class.new(goal_mode: "target"))
        .to validate_presence_of(:target_date)
    end

    it "must not be in the past when set" do
      deck = create(:deck)

      expect(deck.update(**target_attributes, target_date: Date.yesterday))
        .to be(false)
    end

    it "lets the deck be saved after the date passes" do
      deck = create(:deck, **target_attributes)
      travel_to(2.days.from_now)

      expect(deck.update(study_goal: 10)).to be(true)
    end

    it "must leave time for every card's waits" do
      deck = create(:basic_card).deck

      expect(deck.update(**target_attributes, target_date: Date.current + 10))
        .to be(false)
    end

    it "may be the soonest the cards can be finished" do
      deck = create(:basic_card).deck

      expect(deck.update(**target_attributes, target_date: Date.current + 11))
        .to be(true)
    end

    it "names the soonest date in its error" do
      travel_to(Time.zone.local(2026, 12, 6, 12))
      deck = create(:basic_card).deck
      message = /before Thursday, December 17, the soonest the deck can be/

      expect { deck.update!(**target_attributes) }
        .to raise_error(ActiveRecord::RecordInvalid, message)
    end
  end

  describe "#soonest_finish_on" do
    it "is today with nothing left to finish" do
      deck = create(:basic_card, :done).deck

      expect(deck.soonest_finish_on).to eq(Date.current)
    end

    it "leaves a new card its three waits" do
      deck = create(:basic_card).deck

      expect(deck.soonest_finish_on).to eq(Date.current + 11)
    end

    it "counts a waiting card from the day it is due" do
      deck = create(:basic_card, :correct_today, correct_streak: 2).deck

      expect(deck.soonest_finish_on).to eq(Date.current + 10)
    end

    it "counts a card due already from today" do
      card = create(:basic_card, correct_streak: 3)
      card.update!(last_correct_at: 30.days.ago)

      expect(card.deck.soonest_finish_on).to eq(Date.current)
    end

    it "goes by the card that takes longest" do
      deck = create(:deck)
      create(:basic_card, deck:, correct_streak: 3)
      create(:basic_card, deck:, correct_streak: 1)

      expect(deck.soonest_finish_on).to eq(Date.current + 10)
    end
  end

  describe ".ordered" do
    it "returns decks sorted by name" do
      zebra = create(:deck, name: "Zebra")
      alpha = create(:deck, name: "Alpha", user: zebra.user)

      expect(described_class.ordered).to eq([alpha, zebra])
    end

    it "sorts flat and language decks together by name" do
      zebra = create(:deck, name: "Zebra")
      alpha = create(:reading_deck, name: "Alpha", user: zebra.user)

      expect(described_class.ordered).to eq([alpha, zebra])
    end
  end

  describe ".goal_unmet_today" do
    def unmet_decks = described_class.goal_unmet_today

    def studied_deck(completed_count, **)
      deck = create(:deck, study_goal: 2, **)
      deck.study_days.create!(studied_on: Date.current, completed_count:)
      deck
    end

    it "includes decks not studied today" do
      deck = create(:deck)

      expect(unmet_decks).to include(deck)
    end

    it "includes decks under their goal" do
      deck = studied_deck(1)

      expect(unmet_decks).to include(deck)
    end

    it "excludes decks that met their goal" do
      deck = studied_deck(2)

      expect(unmet_decks).not_to include(deck)
    end

    it "ignores rows from other days" do
      deck = create(:deck, study_goal: 1)
      deck.study_days.create!(studied_on: Date.yesterday, completed_count: 1)

      expect(unmet_decks).to include(deck)
    end

    it "excludes decks in no-goal mode" do
      deck = create(:deck, goal_mode: "none")

      expect(unmet_decks).not_to include(deck)
    end

    it "excludes music decks" do
      deck = create(:music_deck)

      expect(unmet_decks).not_to include(deck)
    end

    def target_deck_at_its_goal
      deck = create(:deck, :with_target, study_goal: 50)
      study_days = deck.study_days
      study_days.create!(studied_on: Date.current, completed_count: 2, goal: 2)
      deck
    end

    it "compares against the day's goal while a target is active" do
      deck = target_deck_at_its_goal

      expect(unmet_decks).not_to include(deck)
    end

    it "compares against the daily goal on a target day with no goal" do
      deck = create(:deck, :with_target, study_goal: 3)
      deck.study_days.create!(studied_on: Date.current, completed_count: 2)

      expect(unmet_decks).to include(deck)
    end

    it "includes decks in all-due-cards mode past their daily goal" do
      deck = studied_deck(2, goal_mode: "due")

      expect(unmet_decks).to include(deck)
    end
  end

  describe ".publicly_visible" do
    it "includes public decks" do
      deck = create(:deck, visibility: "public")

      expect(described_class.publicly_visible).to include(deck)
    end

    it "excludes private decks" do
      deck = create(:deck, visibility: "private")

      expect(described_class.publicly_visible).not_to include(deck)
    end
  end

  # A card at each level, one finished and one never seen.
  def level_deck
    deck = create(:deck)
    create(:basic_card, deck:, correct_streak: 4, view_count: 4)
    [3, 2, 1].each do |streak|
      create(:basic_card, deck:, correct_streak: streak, view_count: streak)
    end
    create(:basic_card, deck:, view_count: 1)
    create(:basic_card, deck:)
    deck
  end

  # One entry still to finish, then a finished one, in list order.
  def language_deck
    deck = create(:reading_deck, round: 1)
    create(:language_card, deck:)
    create(:language_card, :done, deck:, back: "he; him")
    deck
  end

  describe ".with_progress" do
    def progress_of(deck)
      described_class.with_progress.find(deck.id).attributes
    end

    it "selects each deck's card and done counts alongside its columns" do
      expect(progress_of(level_deck))
        .to include("cards_count" => 6, "done_count" => 1)
    end

    it "counts a deck's cards at each level" do
      counts = (1..Deck::LEVELS).to_h { ["level#{it}_count", 1] }

      expect(progress_of(level_deck)).to include(counts)
    end

    it "counts a language deck's entries and those finished" do
      expect(progress_of(language_deck))
        .to include("cards_count" => 2, "done_count" => 1)
    end

    it "counts a language deck's entries at each level" do
      deck = create(:reading_deck)
      create(:language_card, deck:, correct_streak: 2, view_count: 2)

      expect(progress_of(deck)).to include("level3_count" => 1)
    end

    it "counts a language deck's entry at its common senses' streak" do
      card = create(:language_card, :done)
      curriculum_sense(card, "another meaning")

      expect(progress_of(card.deck)).to include("done_count" => 0)
    end

    it "finishes a music deck's cards at its round" do
      deck = create(:music_deck, round: 2)
      create(:music_card, deck:, correct_streak: 2)

      expect(progress_of(deck)).to include("done_count" => 1)
    end

    def guest_deck_over(source)
      guest = create(:user, :guest)
      create(:reading_deck, word_list: source.word_list, user: guest)
    end

    it "stops a guest's language deck at the limit" do
      stub_const("Deck::GUEST_CARD_LIMIT", 1)
      deck = guest_deck_over(language_deck)

      expect(progress_of(deck))
        .to include("cards_count" => 1, "done_count" => 0)
    end
  end

  describe ".with_entry_counts" do
    def entry_count_of(deck)
      described_class.with_entry_counts.find(deck.id).attributes
    end

    it "counts a flat deck's cards" do
      expect(entry_count_of(level_deck)).to include("cards_count" => 6)
    end

    it "counts a language deck's entries" do
      expect(entry_count_of(language_deck)).to include("cards_count" => 2)
    end
  end

  describe "#card_limit" do
    it "caps a guest's deck" do
      deck = build(:deck, user: build(:user, :guest))

      expect(deck.card_limit).to eq(described_class::GUEST_CARD_LIMIT)
    end

    it "leaves a user's deck uncapped" do
      expect(build(:deck).card_limit).to be_nil
    end
  end

  describe "#cards_count" do
    it "counts the cards when none were selected" do
      expect(level_deck.cards_count).to eq(6)
    end
  end

  describe "#done_count" do
    it "counts finished cards when none were selected" do
      expect(level_deck.done_count).to eq(1)
    end

    it "shares one query with cards_count and all_done?" do
      deck = level_deck.tap(&:cards_count)

      expect { deck.done_count && deck.all_done? }.not_to make_database_queries
    end

    it "counts a music deck again once its round changes" do
      deck = create(:music_deck, round: 1)
      create(:music_card, deck:, correct_streak: 1)
      deck.tap(&:done_count).round = 2

      expect(deck.done_count).to eq(0)
    end
  end

  describe "#level_count" do
    it "counts seen cards at a level when none were selected" do
      expect(level_deck.level_count(1)).to eq(1)
    end

    it "reads the count the rail selected" do
      loaded = described_class.with_progress.find(level_deck.id)

      expect { loaded.level_count(3) }.not_to make_database_queries
    end
  end

  describe "#new_count" do
    it "counts the cards never seen" do
      expect(level_deck.new_count).to eq(1)
    end
  end

  describe "#reload" do
    it "forgets the counts" do
      deck = create(:deck).tap(&:done_count)
      create(:basic_card, :done, deck:)

      expect(deck.reload.done_count).to eq(1)
    end
  end

  describe "#remaining_count" do
    it "is the cards not finished" do
      loaded = described_class.with_progress.find(level_deck.id)

      expect(loaded.remaining_count).to eq(5)
    end
  end

  describe "#generates_distractors?" do
    it "is true when the pool is category" do
      deck = create(:deck, distractor_pool: "category")

      expect(deck.generates_distractors?).to be(true)
    end

    it "is false when the pool is preset" do
      deck = create(:deck, distractor_pool: "preset")

      expect(deck.generates_distractors?).to be(false)
    end
  end

  describe "#name_translation" do
    it "is the translation of its source's title" do
      deck = create(:reading_deck)
      create(:source, word_list: deck.word_list, title_translation: "Spring")

      expect(deck.name_translation).to eq("Spring")
    end

    it "is nil on a deck with no source" do
      deck = create(:deck)

      expect(deck.name_translation).to be_nil
    end
  end

  describe "#finished_snippets" do
    it "leaves out a snippet not yet finished" do
      deck = create(:reading_deck)
      finished = create(:snippet, :finished, word_list: deck.word_list)
      create(:snippet, word_list: deck.word_list)

      expect(deck.finished_snippets).to eq([finished])
    end

    it "holds every finished snippet of the source" do
      first = create(:snippet, :finished)
      second = create(:snippet, :finished, word_list: first.word_list)
      deck = create(:reading_deck, word_list: first.word_list)

      expect(deck.finished_snippets).to eq([first, second])
    end
  end

  describe "#readable_snippets" do
    it "holds the owner's own finished snippets" do
      deck = create(:reading_deck)
      finished = create(:snippet, :finished, word_list: deck.word_list)

      expect(deck.readable_snippets).to eq([finished])
    end

    it "leaves out a snippet the owner may not read" do
      word_list = create(:word_list, user: create(:user))
      create(:snippet, :finished, word_list:)
      deck = create(:reading_deck, word_list:)

      expect(deck.readable_snippets).to be_empty
    end
  end

  def create_shared_source_deck
    snippet = create(:snippet, :finished)
    snippet.source.update!(license: "public_domain")
    create(:reading_deck, word_list: snippet.word_list)
  end

  describe "#shares_texts?" do
    it "is true with a finished snippet others may read" do
      deck = create(:reading_deck)
      word_list = deck.word_list
      create(:source, word_list:, license: "public_domain")
      create(:snippet, :finished, word_list:)

      expect(deck.shares_texts?).to be(true)
    end

    it "is false when no finished snippet may be shared" do
      deck = create(:reading_deck)
      create(:snippet, :finished, word_list: deck.word_list)

      expect(deck.shares_texts?).to be(false)
    end

    it "is false on a deck with no source" do
      deck = create(:deck)

      expect(deck.shares_texts?).to be(false)
    end

    it "loads each source's studyable snippets for every deck at once" do
      2.times { create_shared_source_deck }
      first, second = ReadingDeck.order(:id).to_a
      first.shares_texts?

      expect { second.shares_texts? }.not_to make_database_queries
    end

    it "is false when no snippet of a shareable source is studyable" do
      word_list = create(:snippet).word_list
      word_list.source.update!(license: "public_domain")
      deck = create(:reading_deck, word_list:)

      expect(deck.shares_texts?).to be(false)
    end
  end

  describe "#card" do
    it "finds the deck's card by id" do
      card = create(:basic_card)

      expect(card.deck.card(card.id)).to eq(card)
    end

    it "raises for a card in another deck" do
      card = create(:basic_card)

      expect { create(:deck).card(card.id) }
        .to raise_error(ActiveRecord::RecordNotFound)
    end
  end

  describe "#study_pool" do
    it "takes the first unfinished cards, in deck order" do
      deck = create(:deck)
      create(:basic_card, :done, deck:)
      cards = create_list(:basic_card, 3, deck:)

      expect(deck.study_pool(limit: 2)).to eq(cards.first(2))
    end

    it "puts the highest level first" do
      deck = create(:deck)
      low = create(:basic_card, deck:)
      high = create(:basic_card, deck:, correct_streak: 3)

      expect(deck.study_pool(limit: 5)).to eq([high, low])
    end

    it "leaves out cards answered correctly today" do
      deck = create(:deck, round: 2)
      create(:basic_card, :correct_today, deck:)
      card = create(:basic_card, deck:, last_correct_at: 1.day.ago)

      expect(deck.study_pool(limit: 5)).to eq([card])
    end

    it "practices only the waiting cards" do
      deck = create(:deck, round: 2)
      card = create(:basic_card, :correct_today, deck:)
      create(:basic_card, deck:)

      expect(deck.study_pool(limit: 5, practice: true)).to eq([card])
    end

    it "practices a card waiting from an earlier day" do
      deck = create(:deck)
      card = create(:basic_card, deck:, correct_streak: 2)
      card.update!(last_correct_at: 1.day.ago)

      expect(deck.study_pool(limit: 5, practice: true)).to eq([card])
    end

    def pool_after(days, streak:)
      deck = create(:deck)
      last_correct_at = days.days.ago
      create(:basic_card, deck:, correct_streak: streak, last_correct_at:)
      deck.study_pool(limit: 5)
    end

    it "keeps a card back for three days after level 2" do
      expect(pool_after(2, streak: 2)).to be_empty
    end

    it "studies a card three days after level 2" do
      expect(pool_after(3, streak: 2).size).to eq(1)
    end

    it "keeps a card back for a week after level 3" do
      expect(pool_after(6, streak: 3)).to be_empty
    end

    it "studies a card a week after level 3" do
      expect(pool_after(7, streak: 3).size).to eq(1)
    end

    it "keeps back a card missed on the day of a right answer" do
      expect(pool_after(0, streak: 0)).to be_empty
    end

    it "studies a card missed since a right answer on an earlier day" do
      expect(pool_after(1, streak: 0).size).to eq(1)
    end

    # Late on the 29th in Honolulu, but already the 30th in UTC.
    def honolulu_pool(last_correct_at)
      deck = create(:deck, round: 2)
      create(:basic_card, deck:, correct_streak: 1, last_correct_at:)
      Time.use_zone("Pacific/Honolulu") do
        travel_to(Time.utc(2026, 5, 30, 5)) { deck.study_pool(limit: 5) }
      end
    end

    it "starts the day in the current time zone" do
      pool = honolulu_pool(Time.utc(2026, 5, 29, 23))

      expect(pool).to be_empty
    end
  end

  describe "#waiting?" do
    it "is true when every card left is waiting" do
      deck = create(:deck, round: 2)
      create(:basic_card, :correct_today, deck:)

      expect(deck.waiting?).to be(true)
    end

    it "is false while a card is left to study today" do
      deck = create(:deck, round: 2)
      create(:basic_card, deck:, correct_streak: 1)

      expect(deck.waiting?).to be(false)
    end

    it "is false when every card is finished" do
      deck = create(:deck)
      create(:basic_card, :done, deck:, last_correct_at: Time.current)

      expect(deck.waiting?).to be(false)
    end
  end

  describe "#next_due_on" do
    it "is the day the soonest waiting card is due" do
      deck = create(:deck)
      create(:basic_card, deck:, correct_streak: 3, last_correct_at: 1.day.ago)
      create(:basic_card, deck:, correct_streak: 2, last_correct_at: 1.day.ago)

      expect(deck.next_due_on).to eq(Date.current + 2)
    end

    it "is tomorrow for a card answered right at level 1 today" do
      deck = create(:deck)
      create(:basic_card, :correct_today, deck:)

      expect(deck.next_due_on).to eq(Date.tomorrow)
    end
  end

  describe "#all_done?" do
    it "is true when every card is finished" do
      deck = create(:deck)
      create(:basic_card, deck:, correct_streak: Deck::LEVELS)

      expect(deck.all_done?).to be(true)
    end

    it "is false while a card is unfinished" do
      deck = create(:deck)
      create(:basic_card, deck:, correct_streak: 3)

      expect(deck.all_done?).to be(false)
    end
  end

  describe "#due_count" do
    it "counts the unfinished cards not waiting" do
      deck = create(:deck)
      create_list(:basic_card, 2, deck:)
      create(:basic_card, :done, deck:)
      create(:basic_card, :correct_today, deck:)

      expect(deck.due_count).to eq(2)
    end
  end

  describe "#nothing_to_study?" do
    it "is true once every card is finished" do
      deck = create(:deck)
      create(:basic_card, :done, deck:)

      expect(deck.nothing_to_study?).to be(true)
    end

    it "is false while a card is left to study today" do
      deck = create(:deck)
      create(:basic_card, deck:)

      expect(deck.nothing_to_study?).to be(false)
    end
  end

  # Half its answers right, the assumed 7 of 10 counted in: 3 of 10 here.
  # A card at streak 0 then expects 30 answers to finish, at streak 3, 16.
  def half_right_deck(**)
    deck = create(:deck, **)
    create_list(:basic_card, 2, deck:, view_count: 3)
    answered = { correct_count: 3, view_count: 4 }
    create(:basic_card, deck:, correct_streak: 3, **answered)
    deck
  end

  describe "#hit_rate" do
    it "assumes 7 right answers of 10 before the deck has any" do
      expect(create(:deck).hit_rate).to eq(0.7)
    end

    it "counts the deck's answers in" do
      expect(half_right_deck.hit_rate).to eq(0.5)
    end
  end

  describe "#target_work_left" do
    it "expects each card's answers to finish at the deck's hit rate" do
      expect(half_right_deck.target_work_left).to eq(76)
    end

    it "adds an introduction for a card never seen" do
      deck = half_right_deck
      create(:basic_card, deck:)

      expect(deck.target_work_left).to eq(107)
    end

    it "leaves out finished cards" do
      deck = half_right_deck
      create(:basic_card, :done, deck:)

      expect(deck.target_work_left).to eq(76)
    end

    it "is nothing for a deck without cards" do
      expect(create(:deck).target_work_left).to eq(0)
    end
  end

  describe "#target_label" do
    it "is the deck without a chapter" do
      expect(described_class.new.target_label).to eq("the deck")
    end

    it "is the chapter's label" do
      snippet = create(:snippet, heading: "Capítulo III")

      expect(described_class.new(target_snippet: snippet).target_label)
        .to eq("Capítulo III")
    end
  end

  describe "#target_snippet" do
    def chapter_target(snippet)
      { **target_attributes, target_snippet: snippet }
    end

    it "must be from the deck's text" do
      deck = create(:reading_deck)

      expect(deck.update(chapter_target(create(:snippet)))).to be(false)
    end

    it "may be a chapter of the deck's text" do
      snippet = create(:snippet)
      deck = create(:reading_deck, word_list: snippet.word_list)

      expect(deck.update(chapter_target(snippet))).to be(true)
    end

    it "is cleared outside target mode" do
      snippet = create(:snippet)
      deck = create(:reading_deck, word_list: snippet.word_list)
      deck.update!(chapter_target(snippet))

      expect { deck.update!(goal_mode: "session") }
        .to change_record(deck, :target_snippet_id).to(nil)
    end
  end

  describe "#no_goal?" do
    it "is true in no-goal mode" do
      expect(described_class.new(goal_mode: "none").no_goal?).to be(true)
    end

    it "is false with a daily goal" do
      expect(described_class.new.no_goal?).to be(false)
    end
  end

  describe "#counts_attempts?" do
    it "is true with no goal" do
      deck = described_class.new(goal_mode: "none")

      expect(deck.counts_attempts?).to be(true)
    end

    it "is true with a daily goal" do
      expect(described_class.new.counts_attempts?).to be(true)
    end

    it "is true with a target date" do
      deck = described_class.new(goal_mode: "target")

      expect(deck.counts_attempts?).to be(true)
    end

    it "is false with all due cards" do
      deck = described_class.new(goal_mode: "due")

      expect(deck.counts_attempts?).to be(false)
    end
  end

  describe "#due_mode?" do
    it "is true in all-due-cards mode" do
      expect(described_class.new(goal_mode: "due").due_mode?).to be(true)
    end

    it "is false with a daily goal" do
      expect(described_class.new.due_mode?).to be(false)
    end
  end

  # A target deck with one card, finished or not.
  def target_deck(finished:, target_date: Date.current)
    deck = create(:deck, :with_target)
    travel_to(target_date) { deck.update!(target_date:) }
    streak = finished ? Deck::LEVELS : 0
    create(:basic_card, deck:, correct_streak: streak)
    deck
  end

  describe "#target_active?" do
    it "is false without a target" do
      expect(described_class.new.target_active?).to be(false)
    end

    it "is true while the deck is unfinished" do
      expect(target_deck(finished: false).target_active?).to be(true)
    end

    it "is false once the deck is finished" do
      expect(target_deck(finished: true).target_active?).to be(false)
    end
  end

  describe "#target_missed?" do
    it "is true once the date passes with the deck unfinished" do
      deck = target_deck(finished: false, target_date: Date.yesterday)

      expect(deck.target_missed?).to be(true)
    end

    it "is false on the target date itself" do
      expect(target_deck(finished: false).target_missed?).to be(false)
    end

    it "is false when the deck was finished" do
      deck = target_deck(finished: true, target_date: Date.yesterday)

      expect(deck.target_missed?).to be(false)
    end

    it "is false without a target" do
      expect(described_class.new.target_missed?).to be(false)
    end
  end

  describe "#target_reached?" do
    it "is true once the deck is finished" do
      expect(target_deck(finished: true).target_reached?).to be(true)
    end

    it "is false while the deck is unfinished" do
      expect(target_deck(finished: false).target_reached?).to be(false)
    end

    it "is false without a target" do
      expect(described_class.new.target_reached?).to be(false)
    end
  end

  describe "#target_goal" do
    def target_deck(target_date:)
      half_right_deck(goal_mode: "target", target_date:)
    end

    it "is nil without an active target" do
      expect(create(:deck).target_goal).to be_nil
    end

    it "spreads the work left over the days left, including today" do
      deck = target_deck(target_date: Date.tomorrow)

      expect(deck.target_goal).to eq(38)
    end

    it "puts all the work left on the target date itself" do
      deck = target_deck(target_date: Date.current)

      expect(deck.target_goal).to eq(76)
    end

    it "puts all the work left on today once the date has passed" do
      deck = target_deck(target_date: Date.current)
      travel_to(3.days.from_now)

      expect(deck.target_goal).to eq(76)
    end
  end

  describe "#next_target_goal" do
    def target_deck(target_date:)
      half_right_deck(goal_mode: "target", target_date:)
    end

    it "is nil without an active target" do
      expect(create(:deck).next_target_goal).to be_nil
    end

    it "spreads the work left over the days after today" do
      deck = target_deck(target_date: 2.days.from_now.to_date)

      expect(deck.next_target_goal).to eq(38)
    end

    it "is nil on the target date itself" do
      deck = target_deck(target_date: Date.current)

      expect(deck.next_target_goal).to be_nil
    end

    it "is nil once the date has passed" do
      deck = target_deck(target_date: Date.current)
      travel_to(3.days.from_now)

      expect(deck.next_target_goal).to be_nil
    end
  end

  describe "#cards_to_lower_goal" do
    def target_deck(target_date:)
      half_right_deck(goal_mode: "target", target_date:)
    end

    it "is nil without an active target" do
      expect(create(:deck).cards_to_lower_goal).to be_nil
    end

    it "is a card for each day after today" do
      # 76 cards left over 4 days is 19 a day; 4 more brings it to 18 a day.
      deck = target_deck(target_date: 4.days.from_now.to_date)

      expect(deck.cards_to_lower_goal).to eq(4)
    end

    it "is all the work left once tomorrow's goal is one card" do
      deck = target_deck(target_date: 100.days.from_now.to_date)

      expect(deck.cards_to_lower_goal).to eq(76)
    end

    it "is all the work left on the target date itself" do
      deck = target_deck(target_date: Date.current)

      expect(deck.cards_to_lower_goal).to eq(76)
    end
  end

  describe "#answer_options" do
    it "lists every card's back with its reading and front" do
      deck = create(:deck)
      create(:basic_card, deck:, front: "P", back: "Paris", reading: "pa-ree")
      create(:basic_card, deck:, front: "R", back: "Rome")

      expect(deck.answer_options)
        .to contain_exactly(["Paris", "pa-ree", "P"], ["Rome", nil, "R"])
    end

    it "leaves out the given card" do
      deck = create(:deck)
      create(:basic_card, deck:, back: "Paris")
      excluded = create(:basic_card, deck:, back: "Rome")

      options = deck.answer_options(except: excluded)

      expect(options.map(&:first)).to eq(["Paris"])
    end

    it "narrows to the cards filed under a category" do
      deck = create(:deck)
      create(:basic_card, deck:, back: "2", category: "Math")
      create(:basic_card, deck:, back: "Blue", category: "Art")

      expect(deck.answer_options(category: "Math").map(&:first)).to eq(["2"])
    end
  end

  describe "#cards_in_order" do
    it "lists the cards in deck order" do
      deck = create(:deck)
      first = create(:basic_card, deck:)
      second = create(:basic_card, deck:)

      expect(deck.cards_in_order).to eq([first, second])
    end

    it "stops at the limit" do
      deck = create(:deck)
      first = create(:basic_card, deck:)
      create(:basic_card, deck:)

      expect(deck.cards_in_order(limit: 1)).to eq([first])
    end
  end

  describe "#reading_pairs" do
    it "reads sibling (front, reading) pairs from the card columns" do
      deck = create(:deck)
      create(:basic_card, deck:, front: "两", reading: "liǎng")
      excluded = create(:basic_card, deck:, front: "三", reading: "sān")

      expect(deck.reading_pairs(except: excluded))
        .to contain_exactly(["两", "liǎng"])
    end
  end

  describe "#readings?" do
    it "is true when a card column holds a reading" do
      deck = create(:deck)
      create(:basic_card, deck:, reading: "liǎng")

      expect(deck.readings?).to be(true)
    end

    it "is false when every card's reading is blank" do
      deck = create(:deck)
      create(:basic_card, deck:, reading: nil)
      create(:basic_card, deck:, reading: "")

      expect(deck.readings?).to be(false)
    end
  end

  describe "#mandarin?" do
    it "is true when the word_list language is Mandarin" do
      deck = create(:reading_deck, language: "zh")

      expect(deck.mandarin?).to be(true)
    end

    it "is false when the language is not Mandarin" do
      deck = create(:reading_deck, language: "es")

      expect(deck.mandarin?).to be(false)
    end

    it "is false for a basic deck" do
      deck = create(:deck)

      expect(deck.mandarin?).to be(false)
    end
  end

  describe "#hanzi_chars" do
    it "collects the distinct Han characters across entries" do
      deck = create(:reading_deck)
      create(:language_card, deck:, front: "你好", back: "hello")
      create(:language_card, deck:, front: "好吗", back: "well?")

      expect(deck.hanzi_chars.chars).to contain_exactly("你", "好", "吗")
    end

    it "is empty when no item contains Han characters" do
      deck = create(:reading_deck, language: "es")
      create(:language_card, deck:, front: "hola", back: "hello")

      expect(deck.hanzi_chars).to eq("")
    end
  end

  describe "#publicly_visible?" do
    it "is true when visibility is public" do
      deck = create(:deck, visibility: "public")

      expect(deck.publicly_visible?).to be(true)
    end

    it "is false when visibility is private" do
      deck = create(:deck, visibility: "private")

      expect(deck.publicly_visible?).to be(false)
    end
  end

  describe "#shared?" do
    it "is false when share_token is nil" do
      deck = create(:deck, share_token: nil)

      expect(deck.shared?).to be(false)
    end

    it "is true when share_token is present" do
      deck = create(:deck, share_token: "abc123")

      expect(deck.shared?).to be(true)
    end
  end

  describe "#generate_share_token!" do
    it "sets a non-blank share_token" do
      deck = create(:deck, share_token: nil)

      deck.generate_share_token!

      expect(deck.share_token).to be_present
    end

    it "generates a different token each call" do
      deck = create(:deck, share_token: nil)

      deck.generate_share_token!
      first_token = deck.share_token
      deck.generate_share_token!

      expect(deck.share_token).not_to eq(first_token)
    end
  end

  describe "#revoke_share_token!" do
    it "clears the share_token" do
      deck = create(:deck, share_token: "abc123")

      deck.revoke_share_token!

      expect(deck.share_token).to be_nil
    end
  end
end
