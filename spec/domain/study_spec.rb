# frozen_string_literal: true

RSpec.describe Study do
  # A card past its introduction, so it is asked.
  def seen_card(**) = create(:basic_card, view_count: 1, **)

  def answer_card(deck:, card:, answer: card.back)
    described_class.new(deck:).answer_card(card_id: card.id, answer:)
  end

  describe ".for" do
    it "returns a Study for a text deck" do
      deck = create(:deck)

      expect(described_class.for(deck:)).to be_an_instance_of(described_class)
    end

    it "returns a MusicStudy for a music deck" do
      deck = create(:music_deck)

      expect(described_class.for(deck:)).to be_an_instance_of(MusicStudy)
    end
  end

  describe "#level" do
    it "is one past the card's streak" do
      card = create(:basic_card, correct_streak: 1)

      expect(described_class.new(deck: card.deck).level).to eq(2)
    end
  end

  describe "#pick_next_card" do
    def next_after(card)
      described_class.new(deck: card.deck, exclude_card_id: card.id).next_card
    end

    it "returns a card when not-done cards exist" do
      deck = create(:deck)
      create(:basic_card, deck:)

      study = described_class.new(deck:)

      expect(study.next_card).to be_a(Card)
    end

    it "limits cards to the window" do
      stub_const("Study::WINDOW", 5)
      deck = create(:deck)
      create_list(:basic_card, 10, deck:)
      card = described_class.new(deck:).next_card

      expect(deck.cards.not_done(1).ordered.limit(5)).to include(card)
    end

    it "studies the highest level first" do
      deck = create(:deck)
      create(:basic_card, deck:)
      high = create(:basic_card, deck:, correct_streak: 1, view_count: 1)

      expect(described_class.new(deck:).next_card).to eq(high)
    end

    it "keeps to the highest level's batch" do
      deck = create(:deck)
      high = create(:basic_card, deck:, correct_streak: 2, view_count: 2)
      create(:basic_card, deck:)

      study = described_class.new(deck:, exclude_card_id: high.id)

      expect(study.next_card).to eq(high)
    end

    it "returns nil when no cards available" do
      deck = create(:deck)

      study = described_class.new(deck:)

      expect(study.next_card).to be_nil
    end

    it "does not return done cards as next card" do
      deck = create(:deck)
      create(:basic_card, :done, deck:)

      study = described_class.new(deck:)

      expect(study.next_card).to be_nil
    end

    it "does not return cards beyond the window" do
      stub_const("Study::WINDOW", 5)
      deck = create(:deck)
      create_list(:basic_card, 10, deck:)
      card = described_class.new(deck:).next_card

      expect(deck.cards.not_done(1).ordered.offset(5)).not_to include(card)
    end

    it "excludes the given card when others are available" do
      deck = create(:deck)
      create_list(:basic_card, 3, deck:)
      excluded = deck.cards.first
      card = described_class.new(deck:, exclude_card_id: excluded.id).next_card

      expect(card).not_to eq(excluded)
    end

    it "returns the excluded card when it is the only one left" do
      deck = create(:deck)
      excluded = create(:basic_card, deck:)

      study = described_class.new(deck:, exclude_card_id: excluded.id)

      expect(study.next_card).to eq(excluded)
    end

    it "picks the first unseen card in the pool" do
      deck = create(:deck)
      create(:basic_card, deck:, view_count: 1)
      unseen = create_list(:basic_card, 2, deck:)

      expect(described_class.new(deck:).next_card).to eq(unseen.first)
    end

    it "introduces no new word once enough words are seen" do
      stub_const("Study::NEW_WORDS", 1)
      deck = create(:deck)
      seen = seen_card(deck:)
      create(:basic_card, deck:)

      expect(described_class.new(deck:).next_card).to eq(seen)
    end

    it "counts the excluded card among the words seen" do
      stub_const("Study::NEW_WORDS", 2)
      deck = create(:deck)
      excluded, seen = Array.new(2) { seen_card(deck:) }
      create(:basic_card, deck:)

      expect(next_after(excluded)).to eq(seen)
    end

    it "introduces a new word when the only seen one is excluded" do
      stub_const("Study::NEW_WORDS", 1)
      deck = create(:deck)
      excluded = seen_card(deck:)
      unseen = create(:basic_card, deck:)

      expect(next_after(excluded)).to eq(unseen)
    end

    it "skips the excluded card when picking an unseen one" do
      deck = create(:deck)
      excluded, unseen = create_list(:basic_card, 2, deck:)
      study = described_class.new(deck:, exclude_card_id: excluded.id)

      expect(study.next_card).to eq(unseen)
    end

    it "picks a seen card when none are unseen" do
      deck = create(:deck)
      card = create(:basic_card, deck:, view_count: 1)

      expect(described_class.new(deck:).next_card).to eq(card)
    end

    it "pins next_card to the given card_id" do
      deck = create(:deck)
      card = create(:basic_card, deck:)
      create(:basic_card, deck:)

      study = described_class.new(deck:, card_id: card.id)

      expect(study.next_card).to eq(card)
    end

    it "does not pick a card when the study is built" do
      deck = create(:deck)
      create(:basic_card, deck:)

      expect { described_class.new(deck:) }.not_to make_database_queries
    end

    it "keeps the card it picked" do
      deck = create(:deck)
      card = create(:basic_card, deck:)
      study = described_class.new(deck:).tap(&:next_card)
      card.update!(correct_streak: Deck::LEVELS)

      expect(study.next_card).to eq(card)
    end
  end

  describe "#presentation_mode" do
    def study_of(streak, reading: nil, **)
      card = seen_card(correct_streak: streak, reading:)
      described_class.new(deck: card.deck, **)
    end

    def pinned(streak, reading: nil)
      card = create(:basic_card, correct_streak: streak, reading:)
      described_class.new(deck: card.deck, card_id: card.id)
    end

    it "returns :intro for a word never seen" do
      card = create(:basic_card)

      expect(described_class.new(deck: card.deck).presentation_mode)
        .to eq(:intro)
    end

    it "asks a word above level 1 even when never seen" do
      card = create(:basic_card, correct_streak: 1)

      expect(described_class.new(deck: card.deck).presentation_mode)
        .to eq(:multiple_choice)
    end

    it "returns :multiple_choice at level 1" do
      expect(study_of(0, reading: "liǎng").presentation_mode)
        .to eq(:multiple_choice)
    end

    it "returns :reading at level 2 for a card with a reading" do
      expect(study_of(1, reading: "liǎng").presentation_mode).to eq(:reading)
    end

    it "returns :multiple_choice at level 2 for a card without a reading" do
      expect(study_of(1).presentation_mode).to eq(:multiple_choice)
    end

    it "returns :multiple_choice at level 2 once the reading is confirmed" do
      expect(pinned(1, reading: "liǎng").presentation_mode)
        .to eq(:multiple_choice)
    end

    it "returns :reading at level 3 for a card with a reading" do
      expect(study_of(2, reading: "liǎng").presentation_mode).to eq(:reading)
    end

    it "returns :fuzzy_reading at level 4 for a card with a reading" do
      expect(study_of(3, reading: "liǎng").presentation_mode)
        .to eq(:fuzzy_reading)
    end

    it "returns :fuzzy_find at level 4 once the reading is confirmed" do
      expect(pinned(3, reading: "liǎng").presentation_mode).to eq(:fuzzy_find)
    end

    it "returns :fuzzy_find at level 3 for a card without a reading" do
      expect(study_of(2).presentation_mode).to eq(:fuzzy_find)
    end

    it "returns :fuzzy_find at level 3 once the reading is confirmed" do
      expect(pinned(2, reading: "liǎng").presentation_mode).to eq(:fuzzy_find)
    end
  end

  describe "#prompt_reading" do
    it "shows a homograph's reading on the translation question" do
      study = described_class.new(deck: twins(correct_streak: 0))

      expect(study.prompt_reading).to eq(study.next_card.reading)
    end

    it "hides a homograph's reading during the reading stage" do
      deck = twins(correct_streak: 1)

      expect(described_class.new(deck:).prompt_reading).to be_nil
    end

    it "hides a homograph's reading when its example word tells it apart" do
      deck = twins(correct_streak: 0, example_word: "过去")

      expect(described_class.new(deck:).prompt_reading).to be_nil
    end

    it "shows a confirmed reading" do
      deck = create(:deck)
      card = create(:basic_card, deck:, reading: "liǎng", correct_streak: 1)

      study = described_class.new(deck:, card_id: card.id)

      expect(study.prompt_reading).to eq("liǎng")
    end

    it "hides the reading of a card that isn't a homograph" do
      deck = create(:deck)
      create(:basic_card, deck:, reading: "liǎng")

      expect(described_class.new(deck:).prompt_reading).to be_nil
    end
  end

  describe "#option_readings" do
    def seen_word(deck, **) = create(:language_card, deck:, view_count: 1, **)

    it "gives each option at level 1 the reading of the word it translates" do
      deck = create(:reading_deck)
      seen_word(deck, front: "花", back: "flower", reading: "huā")
      seen_word(deck, front: "草", back: "grass", reading: "cǎo")

      expect(described_class.new(deck:).option_readings)
        .to eq("flower" => "huā", "grass" => "cǎo")
    end

    it "gives a new word's one option its reading" do
      deck = create(:reading_deck)
      create(:language_card, deck:, back: "flower", reading: "huā")

      expect(described_class.new(deck:).option_readings)
        .to eq("flower" => "huā")
    end

    it "gives a preset distractor no reading" do
      deck = create(:deck, distractor_pool: "preset")
      create(:basic_card, deck:, back: "Paris", distractors: ["London"])

      expect(described_class.new(deck:).option_readings["London"]).to be_nil
    end

    it "matches the options shown" do
      deck = create(:reading_deck)
      create(:language_card, deck:, back: "flower", reading: "huā")
      study = described_class.new(deck:)

      expect(study.option_readings.keys).to eq(study.possible_answers)
    end

    it "gives none from level 2" do
      deck = create(:deck)
      create(:basic_card, deck:, reading: "liǎng", correct_streak: 1)

      expect(described_class.new(deck:).option_readings).to eq({})
    end

    it "gives none when the question shows a homograph's reading" do
      deck = twins(correct_streak: 0)

      expect(described_class.new(deck:).option_readings).to eq({})
    end
  end

  # A language deck holding two words written alike, at the given streak.
  def twins(correct_streak:, example_word: nil)
    deck = create(:reading_deck)
    fields = { deck:, front: "过", correct_streak:, example_word: }
    ["guò", "guo"].each do |reading|
      create(:language_card, **fields, reading:)
    end
    deck
  end

  describe "#possible_answers" do
    it "returns empty array when no next card" do
      deck = create(:deck)
      study = described_class.new(deck:)

      expect(study.possible_answers).to eq([])
    end

    it "includes the correct answer" do
      deck = create(:deck)
      create(:basic_card, deck:, back: "Paris")

      study = described_class.new(deck:)

      expect(study.possible_answers).to include("Paris")
    end

    it "offers only the answer for a new word" do
      deck = create(:deck)
      create(:basic_card, deck:, back: "Paris", distractors: ["London"])

      expect(described_class.new(deck:).possible_answers).to eq(["Paris"])
    end

    it "includes first wrong answer from card history" do
      deck = create(:deck)
      seen_card(deck:, distractors: ["London", "Berlin"])

      study = described_class.new(deck:)

      expect(study.possible_answers).to include("London")
    end

    it "includes second wrong answer from card history" do
      deck = create(:deck)
      seen_card(deck:, distractors: ["London", "Berlin"])

      study = described_class.new(deck:)

      expect(study.possible_answers).to include("Berlin")
    end

    it "includes cards from same category" do
      deck = create(:deck)
      seen_card(deck:, back: "Paris", category: "Geography")
      seen_card(deck:, back: "London", category: "Geography")

      study = described_class.new(deck:)

      expect(study.possible_answers).to include("London")
    end

    context "when wrong answer matches a same-category card" do
      it "does not duplicate the answer" do
        deck = create(:deck)
        seen_card(deck:, category: "Geo", distractors: ["B"])
        seen_card(deck:, category: "Geo", back: "B")

        answers = described_class.new(deck:).possible_answers

        expect(answers.tally.values).to all(eq(1))
      end
    end

    it "leaves out remembered distractors sharing a gloss with the answer" do
      deck = create(:deck)
      back = "absurd; dissipated"
      seen_card(deck:, back:, distractors: ["absurd"])

      answers = described_class.new(deck:).possible_answers

      expect(answers).not_to include("absurd")
    end

    it "leaves out sibling backs sharing a gloss with the answer" do
      deck = create(:deck)
      card = seen_card(deck:, back: "absurd")
      seen_card(deck:, back: "dissipated; absurd")

      answers = described_class.new(deck:, card_id: card.id).possible_answers

      expect(answers).to eq(["absurd"])
    end

    it "shows sibling backs with the same glosses in another order once" do
      deck = create(:deck)
      seen_card(deck:, back: "absurd")
      seen_card(deck:, back: "at the; to the")
      seen_card(deck:, back: "to the; at the")

      expect(described_class.new(deck:).possible_answers.length).to eq(2)
    end

    it "shows reordered remembered distractors once" do
      deck = create(:deck)
      distractors = ["at the; to the", "to the; at the"]
      seen_card(deck:, back: "absurd", distractors:)

      answers = described_class.new(deck:).possible_answers

      expect(answers.length).to eq(2)
    end

    it "leaves out a sibling back reordering a remembered distractor" do
      deck = create(:deck)
      distractors = ["at the; to the"]
      seen_card(deck:, back: "absurd", distractors:)
      seen_card(deck:, back: "to the; at the")

      expect(described_class.new(deck:).possible_answers.length).to eq(2)
    end

    it "shows sibling backs sharing a gloss with one another once" do
      deck = create(:deck)
      seen_card(deck:, back: "absurd")
      seen_card(deck:, back: "to the")
      seen_card(deck:, back: "to the; at the")

      expect(described_class.new(deck:).possible_answers.length).to eq(2)
    end

    it "leaves out a sibling back sharing a gloss with a remembered one" do
      deck = create(:deck)
      seen_card(deck:, back: "absurd", distractors: ["to the"])
      seen_card(deck:, back: "to the; at the")

      expect(described_class.new(deck:).possible_answers.length).to eq(2)
    end

    it "shows remembered distractors sharing a gloss with one another once" do
      deck = create(:deck)
      distractors = ["to the", "to the; at the"]
      seen_card(deck:, back: "absurd", distractors:)

      expect(described_class.new(deck:).possible_answers.length).to eq(2)
    end

    it "samples at most 4 wrong answers from the card's distractors" do
      deck = create(:deck)
      seen_card(deck:, distractors: ["A", "B", "C", "D", "E"])

      study = described_class.new(deck:)

      expect(study.possible_answers.size).to eq(5)
    end

    it "includes cards from other categories when needed" do
      deck = create(:deck)
      seen_card(deck:, back: "Paris", category: "Geography")
      seen_card(deck:, back: "Four", category: "Math")

      study = described_class.new(deck:)

      expect(study.possible_answers).to include("Four")
    end

    it "leaves out other categories when its own fills the options" do
      deck = create(:deck)
      create(:basic_card, deck:, back: "Four", category: "Math")
      create_list(:basic_card, 5, deck:, category: "Geography")
      study = described_class.new(deck:, card_id: deck.cards.last.id)

      expect(study.possible_answers).not_to include("Four")
    end

    context "when options show readings" do
      def flower_study(deck, reading: "huā", **)
        card = seen_card(deck:, front: "花", reading:, **)
        described_class.new(deck:, card_id: card.id)
      end

      def siblings(deck, fronts, category: nil)
        fronts.each do |front|
          create(:basic_card, deck:, front:, back: front, category:)
        end
      end

      it "prefers decoys with as many characters as the prompt" do
        deck = create(:deck)
        siblings(deck, ["草", "树", "叶", "根"])
        siblings(deck, ["花园"])

        expect(flower_study(deck).possible_answers).not_to include("花园")
      end

      it "prefers the card's category among decoys of one count" do
        deck = create(:deck)
        siblings(deck, ["草", "树", "叶", "根"], category: "Nature")
        siblings(deck, ["手"])
        study = flower_study(deck, category: "Nature")

        expect(study.possible_answers).not_to include("手")
      end

      it "counts a remembered decoy, which shows no reading, as matching" do
        deck = create(:deck)
        siblings(deck, ["花园", "草地", "树林", "叶子"])
        study = flower_study(deck, distractors: ["rose"])

        expect(study.possible_answers).to include("rose")
      end

      it "takes only the card's own decoys on a preset deck" do
        deck = create(:deck, distractor_pool: "preset")
        siblings(deck, ["草"])
        study = flower_study(deck, distractors: ["rose"])

        expect(study.possible_answers).not_to include("草")
      end

      it "keeps the card's category first for a card with no reading" do
        deck = create(:deck)
        siblings(deck, ["花园", "草地", "树林", "叶子"], category: "Nature")
        siblings(deck, ["草"])
        study = flower_study(deck, reading: nil, category: "Nature")

        expect(study.possible_answers).not_to include("草")
      end
    end

    it "looks up no siblings when the card's distractors fill the options" do
      deck = create(:deck)
      create(:basic_card, deck:, distractors: ["A", "B", "C", "D"])
      study = described_class.new(deck:).tap { it.next_card.decoys }

      expect { study.possible_answers }.not_to make_database_queries
    end

    context "when in fuzzy find mode" do
      def fuzzy_find_deck = create(:deck)

      def almost_done_card(deck, back)
        create(:basic_card, deck:, back:, correct_streak: Deck::LEVELS - 1)
      end

      it "returns all back values for cards in the deck" do
        deck = fuzzy_find_deck
        almost_done_card(deck, "Paris")
        create(:basic_card, :done, deck:, back: "London")

        answers = described_class.new(deck:).possible_answers

        expect(answers).to contain_exactly("Paris", "London")
      end

      it "deduplicates repeated back values" do
        deck = fuzzy_find_deck
        almost_done_card(deck, "Paris")
        create(:basic_card, :done, deck:, back: "Paris")

        answers = described_class.new(deck:).possible_answers

        expect(answers).to eq(["Paris"])
      end

      it "leaves out backs sharing a gloss with the answer" do
        deck = fuzzy_find_deck
        almost_done_card(deck, "to sleep")
        create(:basic_card, :done, deck:, back: "to sleep; to go to bed")

        answers = described_class.new(deck:).possible_answers

        expect(answers).to eq(["to sleep"])
      end

      it "keeps the answer when another back holds one of its glosses" do
        deck = fuzzy_find_deck
        almost_done_card(deck, "to go out; to come out")
        create(:basic_card, :done, deck:, back: "to go out")

        answers = described_class.new(deck:).possible_answers

        expect(answers).to eq(["to go out; to come out"])
      end
    end

    context "when in fuzzy reading mode" do
      def deck_with_prompt(reading:)
        deck = create(:deck)
        create(:basic_card, deck:, reading:, correct_streak: Deck::LEVELS - 1)
        deck
      end

      it "returns every reading in the deck" do
        deck = deck_with_prompt(reading: "liǎng")
        create(:basic_card, :done, deck:, reading: "sān")

        expect(described_class.new(deck:).possible_answers)
          .to contain_exactly("liǎng", "sān")
      end

      it "deduplicates repeated readings" do
        deck = deck_with_prompt(reading: "shì")
        create(:basic_card, :done, deck:, reading: "shì")

        expect(described_class.new(deck:).possible_answers).to eq(["shì"])
      end

      it "skips cards without a reading" do
        deck = deck_with_prompt(reading: "liǎng")
        create(:basic_card, :done, deck:, reading: nil)

        expect(described_class.new(deck:).possible_answers).to eq(["liǎng"])
      end

      it "excludes the readings of homograph twins" do
        study = described_class.new(deck: twins(correct_streak: 2))

        expect(study.possible_answers).to eq([study.next_card.reading])
      end
    end

    context "when in reading mode" do
      # A deck holding the level 2 prompt card the study will pick.
      def deck_with_prompt(front:, reading:)
        deck = create(:deck)
        create(:basic_card, deck:, front:, reading:, correct_streak: 1)
        deck
      end

      it "includes the card's reading" do
        deck = deck_with_prompt(front: "两", reading: "liǎng")

        expect(described_class.new(deck:).possible_answers).to include("liǎng")
      end

      it "uses sibling readings as decoys" do
        deck = deck_with_prompt(front: "两", reading: "liǎng")
        create(:basic_card, :done, deck:, reading: "sān")

        expect(described_class.new(deck:).possible_answers)
          .to contain_exactly("liǎng", "sān")
      end

      it "excludes sibling readings equal to the card's own" do
        deck = deck_with_prompt(front: "是", reading: "shì")
        create(:basic_card, :done, deck:, reading: "shì")

        expect(described_class.new(deck:).possible_answers).to eq(["shì"])
      end

      it "excludes the readings of homograph twins" do
        study = described_class.new(deck: twins(correct_streak: 1))

        expect(study.possible_answers).to eq([study.next_card.reading])
      end

      it "skips siblings without a reading" do
        deck = deck_with_prompt(front: "两", reading: "liǎng")
        create(:basic_card, :done, deck:)

        expect(described_class.new(deck:).possible_answers).to eq(["liǎng"])
      end

      it "deduplicates repeated sibling readings" do
        deck = deck_with_prompt(front: "两", reading: "liǎng")
        create(:basic_card, :done, deck:, reading: "sān")
        create(:basic_card, :done, deck:, reading: "sān")

        answers = described_class.new(deck:).possible_answers

        expect(answers.tally.values).to all(eq(1))
      end

      def create_siblings(deck, readings)
        readings.each { |reading| create(:basic_card, :done, deck:, reading:) }
      end

      it "prefers decoys whose front matches the prompt's character count" do
        deck = deck_with_prompt(front: "学生", reading: "abcd")
        create(:basic_card, :done, deck:, front: "九十百千万", reading: "uvwx")
        create_filler_siblings(deck)

        expect(described_class.new(deck:).possible_answers)
          .not_to include("uvwx")
      end

      it "offers at most five options" do
        deck = deck_with_prompt(front: "妈", reading: "mā")
        create_siblings(deck, ["bà", "gē", "dì", "yī", "èr"])

        expect(described_class.new(deck:).possible_answers.size).to eq(5)
      end

      def create_reading_siblings(deck, pairs)
        pairs.each do |front, reading|
          create(:basic_card, :done, deck:, front:, reading:)
        end
      end

      # Four filler siblings with two-character fronts that share no character
      # with the prompts below.
      def create_filler_siblings(deck)
        fillers =
          [["一二", "efgh"], ["三四", "ijkl"], ["五六", "mnop"], ["七八", "qrst"]]
        create_reading_siblings(deck, fillers)
      end

      # The single-character version of the fillers above.
      def create_single_char_fillers(deck)
        pairs = [["一", "efgh"], ["二", "ijkl"], ["三", "mnop"], ["四", "qrst"]]
        create_reading_siblings(deck, pairs)
      end

      it "anchors a decoy on the prompt's first character" do
        deck = deck_with_prompt(front: "学生", reading: "abcd")
        create(:basic_card, :done, deck:, front: "学校", reading: "abzzzz")
        create_filler_siblings(deck)

        expect(described_class.new(deck:).possible_answers).to include("abzzzz")
      end

      it "anchors a decoy on the prompt's last character" do
        deck = deck_with_prompt(front: "学生", reading: "abcd")
        create(:basic_card, :done, deck:, front: "先生", reading: "zzzzcd")
        create_filler_siblings(deck)

        expect(described_class.new(deck:).possible_answers).to include("zzzzcd")
      end

      it "does not anchor decoys for a single-character prompt" do
        deck = deck_with_prompt(front: "人", reading: "abcd")
        create(:basic_card, :done, deck:, front: "人们", reading: "abzzzz")
        create_single_char_fillers(deck)

        expect(described_class.new(deck:).possible_answers)
          .not_to include("abzzzz")
      end

      it "does not anchor a shared-character sibling of a different count" do
        deck = deck_with_prompt(front: "学生", reading: "abcd")
        create(:basic_card, :done, deck:, front: "学校图书馆", reading: "abzzzz")
        create_filler_siblings(deck)

        expect(described_class.new(deck:).possible_answers)
          .not_to include("abzzzz")
      end

      it "does not duplicate a sibling matching both ends of the prompt" do
        deck = deck_with_prompt(front: "人中人", reading: "aa")
        create(:basic_card, :done, deck:, front: "人间人", reading: "bb")

        answers = described_class.new(deck:).possible_answers

        expect(answers.tally.values).to all(eq(1))
      end
    end

    context "when deck distractor_pool is 'preset'" do
      def paris_card(deck, distractors)
        seen_card(deck:, back: "Paris", distractors:)
      end

      it "uses only the card's own distractors" do
        deck = create(:deck, distractor_pool: "preset")
        paris_card(deck, ["London", "Berlin"])
        create(:basic_card, :done, deck:, back: "Madrid")

        answers = described_class.new(deck:).possible_answers

        expect(answers).to contain_exactly("Paris", "London", "Berlin")
      end

      it "shows fewer than 4 wrong choices when card has fewer distractors" do
        deck = create(:deck, distractor_pool: "preset")
        paris_card(deck, ["London"])
        create(:basic_card, :done, deck:, back: "Madrid", category: "Geography")

        answers = described_class.new(deck:).possible_answers

        expect(answers).not_to include("Madrid")
      end

      it "shows only the correct answer when card has no distractors" do
        deck = create(:deck, distractor_pool: "preset")
        paris_card(deck, [])
        create(:basic_card, :done, deck:, back: "Madrid")

        answers = described_class.new(deck:).possible_answers

        expect(answers).to eq(["Paris"])
      end

      it "still fills from siblings on a language deck" do
        deck = create(:reading_deck, distractor_pool: "preset")
        create(:language_card, deck:, back: "Paris", view_count: 1)
        create(:language_card, :done, deck:, back: "Madrid")

        answers = described_class.new(deck:).possible_answers

        expect(answers).to contain_exactly("Paris", "Madrid")
      end
    end
  end

  describe "#record_answer" do
    def introduce(card)
      answer = { card_id: card.id.to_s, answer: card.back, stage: "intro" }
      params = ActionController::Parameters.new(answer:)
      described_class.new(deck: card.deck).record_answer(params)
    end

    it "counts a new word's showing as a view" do
      card = create(:basic_card)

      expect { introduce(card) }.to change_record(card, :view_count).to(1)
    end

    it "leaves a new word's streak alone" do
      card = create(:basic_card)

      expect { introduce(card) }.to not_change_record(card, :correct_streak)
    end

    it "marks the result as an introduction" do
      card = create(:basic_card)

      expect(introduce(card)).to be_introduced
    end

    it "counts toward a daily goal" do
      card = create(:basic_card)

      expect(introduce(card)).to be_counted
    end

    it "counts nothing toward all due cards" do
      card = create(:basic_card, deck: create(:deck, goal_mode: "due"))

      expect(introduce(card)).not_to be_counted
    end
  end

  describe "#answer_reading" do
    def reading_card(**attrs)
      create(:basic_card, reading: "liǎng", correct_streak: 1, **attrs)
    end

    def answer_reading(card:, answer:)
      described_class.new(deck: card.deck)
        .answer_reading(card_id: card.id, answer:)
    end

    it "counts a miss toward a daily goal" do
      card = reading_card

      expect(answer_reading(card:, answer: "liàng")).to be_counted
    end

    it "doesn't count a miss toward all due cards" do
      card = reading_card(deck: create(:deck, goal_mode: "due"))

      expect(answer_reading(card:, answer: "liàng")).not_to be_counted
    end

    it "doesn't count a pass, since its translation follows" do
      card = reading_card

      expect(answer_reading(card:, answer: "liǎng")).not_to be_counted
    end

    it "keeps the level the card was asked at after a miss" do
      card = reading_card

      result = answer_reading(card:, answer: "liàng")

      expect(result.level).to eq(2)
    end

    context "when the reading is correct" do
      it "returns reading_passed true" do
        card = reading_card

        result = answer_reading(card:, answer: "liǎng")

        expect(result.reading_passed?).to be(true)
      end

      it "returns correct true" do
        card = reading_card

        result = answer_reading(card:, answer: "liǎng")

        expect(result.correct?).to be(true)
      end

      it "does not change the view count" do
        card = reading_card

        expect { answer_reading(card:, answer: "liǎng") }
          .to not_change_record(card, :view_count)
      end

      it "does not change the correct streak" do
        card = reading_card(correct_streak: 1)

        expect { answer_reading(card:, answer: "liǎng") }
          .to not_change_record(card, :correct_streak)
      end

      it "does not record a distractor" do
        card = reading_card

        expect { answer_reading(card:, answer: "liǎng") }
          .to(not_change { card.reload.distractors })
      end
    end

    context "when the reading is wrong" do
      it "returns reading_passed false" do
        card = reading_card

        result = answer_reading(card:, answer: "sān")

        expect(result.reading_passed?).to be(false)
      end

      it "returns correct false" do
        card = reading_card

        result = answer_reading(card:, answer: "sān")

        expect(result.correct?).to be(false)
      end

      it "resets the correct streak" do
        card = reading_card(correct_streak: 1)

        expect { answer_reading(card:, answer: "sān") }
          .to change_record(card, :correct_streak).from(1).to(0)
      end

      it "increments the view count" do
        card = reading_card(view_count: 0)

        expect { answer_reading(card:, answer: "sān") }
          .to change_record(card, :view_count).from(0).to(1)
      end

      it "does not record the wrong reading as a distractor" do
        card = reading_card

        expect { answer_reading(card:, answer: "sān") }
          .to(not_change { card.reload.distractors })
      end

      it "returns the reading as the correct answer" do
        card = reading_card

        result = answer_reading(card:, answer: "sān")

        expect(result.correct_answer).to eq("liǎng")
      end

      it "includes the reading in result possible_answers" do
        card = reading_card

        result = answer_reading(card:, answer: "sān")

        expect(result.possible_answers).to include("liǎng")
      end

      it "returns the translation as the gloss" do
        card = reading_card(back: "two")

        result = answer_reading(card:, answer: "sān")

        expect(result.gloss).to eq("two")
      end
    end
  end

  describe "#answer_card in practice" do
    def practice_answer(card, answer)
      study = described_class.new(deck: card.deck, practice: true)
      study.answer_card(card_id: card.id, answer:)
    end

    it "leaves a right answer unscored" do
      card = create(:basic_card, :correct_today)

      practice_answer(card, card.back)

      expect(card.reload.correct_count).to eq(0)
    end

    it "resets the streak on a miss" do
      card = create(:basic_card, :correct_today)

      practice_answer(card, "wrong")

      expect(card.reload.correct_streak).to eq(0)
    end

    it "counts a right answer toward a daily goal" do
      card = create(:basic_card, :correct_today)

      expect(practice_answer(card, card.back)).to be_counted
    end

    it "doesn't count a right answer toward all due cards" do
      deck = create(:deck, goal_mode: "due")
      card = create(:basic_card, :correct_today, deck:)

      expect(practice_answer(card, card.back)).not_to be_counted
    end

    it "marks the result as practice" do
      card = create(:basic_card, :correct_today)

      expect(practice_answer(card, card.back).practice?).to be(true)
    end
  end

  describe "#answer_card" do
    it "keeps the level the card was asked at after a right answer" do
      card = create(:basic_card, back: "Paris", correct_streak: 1)
      study = described_class.new(deck: card.deck)

      result = study.answer_card(card_id: card.id, answer: "Paris")

      expect(result.level).to eq(2)
    end

    it "keeps the level the card was asked at after a miss" do
      card = create(:basic_card, back: "Paris", correct_streak: 1)
      study = described_class.new(deck: card.deck)

      result = study.answer_card(card_id: card.id, answer: "London")

      expect(result.level).to eq(2)
    end

    context "when answer is correct" do
      it "increments view count" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris", view_count: 0)
        study = described_class.new(deck:)

        study.answer_card(card_id: card.id, answer: "Paris")

        expect(card.reload.view_count).to eq(1)
      end

      it "increments correct count" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris", correct_count: 0)
        study = described_class.new(deck:)

        study.answer_card(card_id: card.id, answer: "Paris")

        expect(card.reload.correct_count).to eq(1)
      end

      it "increments correct streak" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris", correct_streak: 0)
        study = described_class.new(deck:)

        study.answer_card(card_id: card.id, answer: "Paris")

        expect(card.reload.correct_streak).to eq(1)
      end

      it "finishes a card at the last level" do
        deck = create(:deck)
        card = create(:basic_card, deck:, correct_streak: Deck::LEVELS - 1)
        answer_card(deck:, card:)

        expect(card.reload.done?).to be(true)
      end

      it "keeps a card unfinished below the last level" do
        deck = create(:deck)
        card = create(:basic_card, deck:)
        answer_card(deck:, card:)

        expect(card.reload.done?).to be(false)
      end

      it "counts the answer toward the day's goal" do
        card = create(:basic_card)

        expect(answer_card(deck: card.deck, card:).counted?).to be(true)
      end

      it "leaves the deck's round alone" do
        deck = create(:deck)
        card = create(:basic_card, deck:)

        expect { answer_card(deck:, card:) }.not_to change_record(deck, :round)
      end

      it "returns result with correct true" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris")
        study = described_class.new(deck:)

        result = study.answer_card(card_id: card.id, answer: "Paris")

        expect(result.correct?).to be(true)
      end

      it "returns result with correct answer" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris")
        study = described_class.new(deck:)

        result = study.answer_card(card_id: card.id, answer: "Paris")

        expect(result.correct_answer).to eq("Paris")
      end

      it "returns result with question" do
        deck = create(:deck)
        card = create(:basic_card, deck:, front: "Capital?", back: "Paris")
        study = described_class.new(deck:)

        result = study.answer_card(card_id: card.id, answer: "Paris")

        expect(result.question).to eq("Capital?")
      end

      it "returns result with the answered card" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris")
        study = described_class.new(deck:)

        result = study.answer_card(card_id: card.id, answer: "Paris")

        expect(result.card).to eq(card)
      end

      it "includes the correct answer in result possible_answers" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris")
        study = described_class.new(deck:)

        result = study.answer_card(card_id: card.id, answer: "Paris")

        expect(result.possible_answers).to include("Paris")
      end
    end

    context "when answer is incorrect" do
      it "increments view count" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris", view_count: 0)
        study = described_class.new(deck:)

        study.answer_card(card_id: card.id, answer: "London")

        expect(card.reload.view_count).to eq(1)
      end

      it "resets correct streak" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris", correct_streak: 5)
        study = described_class.new(deck:)

        study.answer_card(card_id: card.id, answer: "London")

        expect(card.reload.correct_streak).to eq(0)
      end

      it "adds wrong answer to card" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris")
        study = described_class.new(deck:)

        study.answer_card(card_id: card.id, answer: "London")

        expect(card.reload.distractors).to eq(["London"])
      end

      it "remembers a language miss for the deck's owner" do
        card = create(:language_card, back: "Paris")
        create(:language_card, deck: card.deck, back: "London")
        described_class.new(deck: card.deck)
          .answer_card(card_id: card.id, answer: "London")

        expect(card.decoys.map(&:first)).to eq(["London"])
      end

      it "adds the wrong answer to the existing distractors" do
        card = create(:basic_card, back: "Paris", distractors: ["Berlin"])
        study = described_class.new(deck: card.deck)

        study.answer_card(card_id: card.id, answer: "London")

        expect(card.reload.distractors).to contain_exactly("London", "Berlin")
      end

      it "removes duplicate wrong answers" do
        card = create(:basic_card, back: "Paris", distractors: ["London"])
        study = described_class.new(deck: card.deck)

        study.answer_card(card_id: card.id, answer: "London")

        expect(card.reload.distractors).to eq(["London"])
      end

      it "counts the answer toward a daily goal" do
        card = create(:basic_card, back: "Paris")

        expect(answer_card(deck: card.deck, card:, answer: "London"))
          .to be_counted
      end

      it "doesn't count the answer toward all due cards" do
        deck = create(:deck, goal_mode: "due")
        card = create(:basic_card, deck:, back: "Paris")

        expect(answer_card(deck:, card:, answer: "London")).not_to be_counted
      end

      it "returns result with correct false" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris")
        study = described_class.new(deck:)

        result = study.answer_card(card_id: card.id, answer: "London")

        expect(result.correct?).to be(false)
      end

      it "returns result with correct answer" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris")
        study = described_class.new(deck:)

        result = study.answer_card(card_id: card.id, answer: "London")

        expect(result.correct_answer).to eq("Paris")
      end

      it "returns result with question" do
        deck = create(:deck)
        card = create(:basic_card, deck:, front: "Capital?", back: "Paris")
        study = described_class.new(deck:)

        result = study.answer_card(card_id: card.id, answer: "London")

        expect(result.question).to eq("Capital?")
      end

      it "returns result with the answered card" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris")
        study = described_class.new(deck:)

        result = study.answer_card(card_id: card.id, answer: "London")

        expect(result.card).to eq(card)
      end

      it "includes the correct answer in result possible_answers" do
        card = create(:basic_card, back: "Paris")
        result = answer_card(deck: card.deck, card:, answer: "London")

        expect(result.possible_answers).to include("Paris")
      end
    end
  end
end
