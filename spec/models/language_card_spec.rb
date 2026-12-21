# frozen_string_literal: true

require "rails_helper"

RSpec.describe LanguageCard do
  def sense_of(card, gloss)
    card.deck.word_list.senses.find_by!(gloss:)
  end

  def counters
    SkillScore.pluck(:correct_count, :correct_streak, :view_count)
  end

  it "is keyed by its senses" do
    card = create(:language_card, back: "he; him")

    expect(card.id).to eq(Sense.order(:id).ids.join("-"))
  end

  it "reads the front and reading from the entry" do
    card = create(:language_card, front: "明白", reading: "míngbai")

    expect(card).to have_attributes(front: "明白", reading: "míngbai")
  end

  it "shows the traditional form on a deck studied in traditional" do
    deck = create(:reading_deck, script: "traditional")
    card = create(:language_card, deck:, front: "干", traditional: "乾")

    expect(card.front).to eq("乾")
  end

  it "puts a noun's article on the front" do
    card = create(:language_card, front: "casa")
    Entry.sole.update!(language: "pt", article: "a")

    expect(card.deck.card(card.id).front).to eq("a casa")
  end

  it "puts the before a noun's glosses" do
    card = create(:language_card, front: "casa", back: "house;home")
    Entry.sole.update!(language: "pt", article: "a")

    expect(card.deck.card(card.id).back).to eq("the house; the home")
  end

  it "leaves the off a gloss English says bare" do
    card = create(:language_card, front: "segunda-feira", back: "Monday")
    Entry.sole.update!(language: "pt", article: "a")
    Sense.sole.update!(bare_gloss: true)

    expect(card.deck.card(card.id).back).to eq("Monday")
  end

  it "rejoins the back from the list's senses in membership order" do
    card = create(:language_card, back: "understand;clear")

    expect(card.back).to eq("understand; clear")
  end

  it "shows only the senses its own list selected" do
    card = create(:language_card, front: "花", back: "flower")
    create(:language_card, front: "花", back: "to spend")

    expect(card.back).to eq("flower")
  end

  it "holds only the senses its own list selected" do
    card = create(:language_card, front: "花", back: "flower")
    create(:language_card, front: "花", back: "to spend")

    expect(card.sense_ids).to eq([sense_of(card, "flower").id])
  end

  it "holds its senses in membership order" do
    card = create(:language_card, back: "understand; clear")
    understand, clear = card.sense_ids
    sense_of(card, "understand").sense_memberships.sole.update!(position: 9)

    expect(card.deck.card(card.id).sense_ids).to eq([clear, understand])
  end

  it "scores only the senses its own list selected" do
    card = create(:language_card, front: "花", back: "flower")
    create(:language_card, front: "花", back: "to spend")

    card.record_correct!

    expect(SkillScore.pluck(:sense_id)).to eq(card.sense_ids)
  end

  it "files under the list's category for the word" do
    card = create(:language_card, category: "Nature")

    expect(card.category).to eq("Nature")
  end

  it "shows the word the list reads it in" do
    card = create(:language_card, example_word: "先生")

    expect(card.example_word).to eq("先生")
  end

  it "takes the word from the first sense the list holds" do
    deck = create(:reading_deck)
    card = create(:language_card, deck:, back: "life; birth")
    deck.word_list.sense_memberships.order(:position).first
      .update!(example_word: "先生")

    expect(deck.card(card.id).example_word).to eq("先生")
  end

  it "shows the example a member sense holds" do
    card = create(
      :language_card, example_front: "一朵花", example_back: "A flower"
    )

    expect(card)
      .to have_attributes(example_front: "一朵花", example_back: "A flower")
  end

  it "has no example when no sense carries one" do
    card = create(:language_card)

    expect(card).to have_attributes(example_front: nil, example_back: nil)
  end

  describe "#done?" do
    it "is true once the weakest sense reaches the round" do
      card = create(:language_card, :done)

      expect(card.done?).to be(true)
    end

    it "is false while any member sense sits below the round" do
      card = create(:language_card, back: "he; him")
      create(:skill_score, sense: sense_of(card, "he"), correct_streak: 1)

      expect(card.deck.card(card.id).done?).to be(false)
    end
  end

  describe "#homograph?" do
    it "is true when the list holds another reading of the headword" do
      card = create(:language_card, front: "过", reading: "guò")
      create(:language_card, deck: card.deck, front: "过", reading: "guo")

      expect(card.homograph?).to be(true)
    end
  end

  describe "#decoys" do
    def remember(card, front:, back:)
      decoy = create(:language_card, deck: card.deck, front:, back:)
      create(
        :sense_distractor,
        user: card.deck.user,
        sense: sense_of(card, card.back),
        distractor_sense: Sense.find(decoy.sense_ids.first),
      )
    end

    it "rejoins the backs of the owner's remembered decoys" do
      card = create(:language_card, distractors: ["London; Londres"])

      expect(card.decoys.map { it.first(2) }).to eq([["London; Londres", nil]])
    end

    it "drops a decoy whose entry left the list" do
      card = create(:language_card, distractors: ["London"])
      SenseDistractor.sole.distractor_sense.sense_memberships.delete_all

      expect(card.decoys).to eq([])
    end

    it "shows cards sharing a back and reading once" do
      card = create(:language_card, front: "x", back: "ex")
      remember(card, front: "い", back: "i")
      remember(card, front: "イ", back: "i")

      expect(card.decoys.map { it.first(2) }).to eq([["i", nil]])
    end
  end

  describe "#record_correct!" do
    it "advances a score on the word's common senses" do
      card = create(:language_card, back: "to spend")
      common = curriculum_sense(card, "flower")

      card.deck.cards_in_order.sole.record_correct!

      expect(SkillScore.find_by!(sense: common).correct_streak).to eq(1)
    end

    it "advances a score on every member sense" do
      card = create(:language_card, back: "he; him")

      card.record_correct!

      expect(counters).to eq([[1, 1, 1]] * 2)
    end

    it "keys the score to the deck's owner and skill" do
      card = create(:language_card)

      card.record_correct!

      expect(SkillScore.sole)
        .to have_attributes(user: card.deck.user, skill: "reading")
    end

    it "builds on a score the sense already carries" do
      card = create(:language_card, correct_streak: 1)

      card.record_correct!

      expect(counters).to eq([[1, 2, 1]])
    end

    it "stops a sense's streak at finished" do
      card = create(:language_card, back: "he; him")
      sense = sense_of(card, "he")
      create(:skill_score, user: card.deck.user, sense:, correct_streak: 4)

      card.record_correct!

      expect(SkillScore.pluck(:correct_streak)).to contain_exactly(4, 1)
    end

    it "leaves a streak already past finished" do
      card = create(:language_card, correct_streak: 5)

      card.record_correct!

      expect(SkillScore.sole.correct_streak).to eq(5)
    end

    it "still counts the answer on a finished sense" do
      card = create(:language_card, correct_streak: 4, view_count: 1)

      card.record_correct!

      expect(counters).to eq([[1, 4, 2]])
    end

    it "advances its own streak" do
      card = create(:language_card)

      card.record_correct!

      expect(card.correct_streak).to eq(1)
    end

    it "notes when each member sense was answered correctly" do
      card = create(:language_card, back: "he; him")

      freeze_time
      card.record_correct!

      expect(SkillScore.pluck(:last_correct_at)).to eq([Time.current] * 2)
    end

    it "updates when a sense was answered correctly" do
      card = create(:language_card)
      travel_to(1.day.ago) { card.record_correct! }

      freeze_time
      card.record_correct!

      expect(SkillScore.sole.last_correct_at).to eq(Time.current)
    end
  end

  describe "#record_view!" do
    it "counts the view and leaves the streak alone" do
      card = create(
        :language_card, correct_count: 2, correct_streak: 2, view_count: 2
      )

      card.record_view!

      expect(counters).to eq([[2, 2, 3]])
    end

    it "starts a score for a word never seen" do
      card = create(:language_card)

      card.record_view!

      expect(counters).to eq([[0, 0, 1]])
    end
  end

  describe "#record_miss!" do
    def gloss_pairs
      SenseDistractor.all.map { |d| [d.sense.gloss, d.distractor_sense.gloss] }
    end

    def pronoun_pairs
      [["he", "she"], ["he", "her"], ["him", "she"], ["him", "her"]]
    end

    it "resets the score's streak and counts the view" do
      card = create(
        :language_card, correct_count: 2, correct_streak: 2, view_count: 2
      )

      card.record_miss!

      expect(counters).to eq([[2, 0, 3]])
    end

    it "resets its own streak" do
      card = create(:language_card, correct_streak: 2)

      card.record_miss!

      expect(card.correct_streak).to eq(0)
    end

    it "links each shown sense to each chosen sense" do
      card = create(:language_card, back: "he; him")
      create(:language_card, deck: card.deck, back: "she; her")

      card.record_miss!("she; her")

      expect(gloss_pairs).to match_array(pronoun_pairs)
    end

    it "records the miss for the deck's owner" do
      card = create(:language_card, back: "he")
      create(:language_card, deck: card.deck, back: "she")

      card.record_miss!("she")

      expect(SenseDistractor.sole.user).to eq(card.deck.user)
    end

    it "makes the chosen back one of the card's distractors" do
      card = create(:language_card, back: "he")
      create(:language_card, deck: card.deck, front: "她", back: "she")

      card.record_miss!("she")

      expect(card.decoys).to eq([["she", nil, "她"]])
    end

    it "counts a repeated miss instead of adding a row" do
      card = create(:language_card, back: "he")
      create(:language_card, deck: card.deck, back: "she")

      2.times { card.record_miss!("she") }

      expect(SenseDistractor.sole.miss_count).to eq(2)
    end

    it "ignores a chosen answer that matches no sibling's back" do
      card = create(:language_card, back: "he")
      create(:language_card, deck: card.deck, back: "she; her")

      card.record_miss!("she")

      expect(SenseDistractor.count).to eq(0)
    end

    it "records no distractor without a chosen answer" do
      card = create(:language_card, back: "he")

      card.record_miss!

      expect(SenseDistractor.count).to eq(0)
    end
  end
end
