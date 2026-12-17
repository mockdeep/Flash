# frozen_string_literal: true

RSpec.describe StudiesController do
  before { login_as(default_user) }

  def word_states
    rendered.all("[data-controller='word-states']", visible: :all)
  end

  def submit_answer(card:, answer:)
    patch(
      deck_study_path(card.deck),
      params: {
        answer: {
          card_id: card.id,
          answer:,
          possible_answers: ["Paris", "London", "Berlin", "Rome"],
        },
      },
    )
  end

  def waiting_deck
    deck = create(:deck, name: "Alpha")
    create(:basic_card, :correct_today, deck:, back: "Paris")
    deck
  end

  def practice_answer(card:, answer:, stage: nil)
    answer = { card_id: card.id, answer:, stage: }.compact
    patch(deck_study_path(card.deck), params: { answer:, practice: true })
  end

  def complete_milestone_goal
    deck = create(:deck, study_goal: 3)
    cards = create_list(:basic_card, 3, deck:, back: "Paris", correct_streak: 0)
    create(:basic_card, deck:)
    cards.each { |card| submit_answer(card:, answer: "Paris") }
    deck
  end

  describe "#show" do
    it "renders the study page", :aggregate_failures do
      card = create(:basic_card)
      get(deck_study_path(card.deck))

      expect(rendered).to have_text("studied")
    end

    it "shows the deck's words by level" do
      deck = create(:deck)
      create(:basic_card, deck:, correct_streak: 1, view_count: 1)
      get(deck_study_path(deck))

      expect(rendered).to have_css(".level-bar__level2")
    end

    it "shows the card's level" do
      card = create(:basic_card, correct_streak: 1)
      get(deck_study_path(card.deck))

      expect(rendered).to have_css(".study-level", text: "Level 2")
    end

    it "shows how far into its text study has reached" do
      deck, = two_page_deck
      sense_id = deck.snippets.first.sentences.first.tokens.first["sense_id"]
      create(:skill_score, sense_id:, view_count: 1)
      get(deck_study_path(deck.tap { create(:language_card, deck: it) }))

      expect(rendered).to have_text("Studying up to page 2")
    end

    it "marks the study level with the page study has reached" do
      deck, = two_page_deck
      sense_id = deck.snippets.first.sentences.first.tokens.first["sense_id"]
      create(:skill_score, sense_id:, view_count: 1)
      get(deck_study_path(deck.tap { create(:language_card, deck: it) }))

      expect(rendered).to have_css(".study-level[data-page='2']")
    end

    it "marks the study level while words are unseen" do
      deck, = two_page_deck
      get(deck_study_path(deck.tap { create(:language_card, deck: it) }))

      expect(rendered).to have_css(".study-level[data-unseen]")
    end

    it "leaves the study level unmarked with no words unseen" do
      card = create(:basic_card)
      get(deck_study_path(card.deck))

      expect(rendered).to have_no_css(".study-level[data-unseen]")
    end

    it "puts study on the first page before any word is seen" do
      card = create(:basic_card)
      get(deck_study_path(card.deck))

      expect(rendered).to have_css(".study-level[data-page='1']")
    end

    it "says when every card is finished" do
      card = create(:basic_card, :done)
      get(deck_study_path(card.deck))

      expect(rendered).to have_text("Deck finished")
    end

    it "shows a homograph's reading under the prompt" do
      deck = create(:reading_deck)
      create(:language_card, deck:, front: "过", reading: "guò")
      create(:language_card, deck:, front: "过", reading: "guo")
      get(deck_study_path(deck))

      expect(rendered).to have_css("#card-reading")
    end

    it "shows the word the list reads the card in" do
      card = create(:language_card, front: "生", example_word: "先生")
      get(deck_study_path(card.deck))

      expect(rendered).to have_css(".card-front__example-word", text: "先生")
    end

    it "shows each option's reading at level 1" do
      deck = create(:reading_deck)
      create(:language_card, deck:, front: "花", back: "flower", reading: "huā")
      get(deck_study_path(deck))

      expect(rendered).to have_css(".answer-reading", text: "(huā)")
    end

    it "does not show the demo banner" do
      card = create(:basic_card)
      get(deck_study_path(card.deck))

      expect(rendered).to have_no_css(".demo-banner")
    end

    it "wires the font controller on a Mandarin deck", :aggregate_failures do
      deck = create(:reading_deck)
      create(:language_card, deck:, front: "他", back: "he; him")
      get(deck_study_path(deck))

      expect(rendered).to have_css(".study-page[data-controller~='font']")
      expect(rendered).to have_css("[data-font='kai']", visible: :all)
    end

    it "omits the font controller on a deck without a language" do
      card = create(:basic_card)
      get(deck_study_path(card.deck))

      expect(rendered).to have_no_css(".study-page[data-controller~='font']")
    end

    it "wires the wake-lock controller on the study frame" do
      card = create(:basic_card)
      get(deck_study_path(card.deck))

      expect(rendered).to have_css(".study-page[data-controller~='wake-lock']")
    end

    it "embeds the deck's hanzi for font prewarming on full page loads" do
      deck = create(:reading_deck)
      create(:language_card, deck:, front: "他", back: "he; him")
      get(deck_study_path(deck))

      expect(rendered).to have_css("[data-font-hanzi-value='他']")
    end

    it "omits the hanzi payload on turbo frame navigations" do
      deck = create(:reading_deck)
      create(:language_card, deck:, front: "他", back: "he; him")
      get(deck_study_path(deck), headers: { "Turbo-Frame" => "study" })

      expect(rendered).to have_no_css("[data-font-hanzi-value]")
    end

    it "resets completed counter when visiting on a new day" do
      card = create(:basic_card, back: "Paris")
      submit_answer(card:, answer: "London")
      travel_to(1.day.from_now)
      get(deck_study_path(card.deck))

      expect(rendered).to have_text("0 / 50 studied")
    end

    context "when the UTC day changes but the user's local day does not" do
      before do
        default_user.update!(time_zone: "America/Los_Angeles")
        card = create(:basic_card, back: "Paris", correct_streak: 0)
        create(:basic_card, deck: card.deck)
        # Both instants fall on the same calendar day in Los Angeles.
        travel_to(Time.utc(2026, 5, 29, 23)) do
          submit_answer(card:, answer: "Paris")
        end
        travel_to(Time.utc(2026, 5, 30, 5)) do
          get(deck_study_path(card.deck))
        end
      end

      it "does not reset the completed counter" do
        expect(rendered).to have_text("1 / 50 studied")
      end
    end

    context "when the user's local day changes" do
      before do
        default_user.update!(time_zone: "America/Los_Angeles")
        card = create(:basic_card, back: "Paris", correct_streak: 0)
        create(:basic_card, deck: card.deck)
        # The second instant crosses midnight in Los Angeles.
        travel_to(Time.utc(2026, 5, 30, 5)) do
          submit_answer(card:, answer: "Paris")
        end
        travel_to(Time.utc(2026, 5, 30, 8)) do
          get(deck_study_path(card.deck))
        end
      end

      it "resets the completed counter at local midnight" do
        expect(rendered).to have_text("0 / 50 studied")
      end
    end

    it "resets completed counter when reset_session param is present" do
      card = create(:basic_card, back: "Paris", correct_streak: 0)
      create(:basic_card, deck: card.deck)
      submit_answer(card:, answer: "Paris")
      get(deck_study_path(card.deck, reset_session: true))

      expect(rendered).to have_text("0 / 50 studied")
    end

    it "sizes the batch to lower tomorrow's goal when keeping going" do
      deck = create(:deck, :with_target, target_date: Date.tomorrow)
      create_list(:basic_card, 3, deck:)
      study_day = deck.study_days.create!(studied_on: Date.current, goal: 5)

      expect { get(deck_study_path(deck, reset_session: true)) }
        .to change_record(study_day, :goal).from(5).to(1)
    end

    it "counts completions separately for each deck" do
      card = create(:basic_card, back: "Paris", correct_streak: 0)
      create(:basic_card, deck: card.deck)
      submit_answer(card:, answer: "Paris")
      get(deck_study_path(create(:basic_card, deck: create(:deck)).deck))

      expect(rendered).to have_text("0 / 50 studied")
    end

    context "when a deck over a text has a chapter target" do
      # The first chapter's word is finished, the second's new.
      def chapter_target_deck
        deck, chapters = chapter_deck(Deck::LEVELS, 0)
        target = { target_date: Date.current, target_snippet: chapters.first }
        deck.tap { it.update!(goal_mode: "target", **target) }
      end

      it "offers each chapter to get up to" do
        get(deck_study_path(chapter_target_deck))

        expect(rendered).to have_css("option", text: "Up to II", visible: :all)
      end

      it "congratulates the learner once the chapter is done" do
        get(deck_study_path(chapter_target_deck))

        expect(rendered).to have_text("You got through I on time!")
      end

      it "offers the next target while the deck is unfinished" do
        get(deck_study_path(chapter_target_deck))

        expect(rendered).to have_button("Set next target")
      end

      it "lets the date picker go as early as today" do
        get(deck_study_path(chapter_target_deck))

        selector = "input[name='deck[target_date]'][min='#{Date.current}']"
        expect(rendered).to have_css(selector, visible: :all)
      end
    end

    it "starts the date picker at the soonest the deck can be finished" do
      deck = create(:basic_card).deck
      get(deck_study_path(deck))

      soonest = Date.current + 11
      selector = "input[name='deck[target_date]'][min='#{soonest}']"
      expect(rendered).to have_css(selector, visible: :all)
    end

    context "when the deck has a target date" do
      # Two cards a step from finished, so today's goal is 2.
      # Two cards a step from finished, never seen: at the assumed hit rate,
      # 11 cards to study.
      def target_deck
        deck = create(:deck, :with_target)
        create_list(:basic_card, 2, deck:, correct_streak: Deck::LEVELS - 1)
        deck
      end

      it "does not prompt for a new date before the date passes" do
        get(deck_study_path(target_deck))

        expect(rendered).to have_no_button("Pick a new date")
      end

      def missed_deck
        deck = target_deck
        travel_to(2.days.from_now)
        deck
      end

      it "says when the target date was missed" do
        get(deck_study_path(missed_deck))

        expect(rendered).to have_text("You didn't get through the deck by")
      end

      it "prompts for a new date once the target date has passed" do
        get(deck_study_path(missed_deck))

        expect(rendered).to have_button("Pick a new date")
      end

      def reached_deck
        deck = target_deck
        deck.cards.each { it.update!(correct_streak: Deck::LEVELS) }
        deck
      end

      it "congratulates the learner once the deck is finished" do
        get(deck_study_path(reached_deck))

        expect(rendered).to have_text("You got through the deck on time!")
      end

      it "lets the learner go back to a daily goal once it's finished" do
        get(deck_study_path(reached_deck))

        expect(rendered).to have_button("Back to a daily goal")
      end

      it "switches back to a daily goal from the prompt" do
        get(deck_study_path(reached_deck))
        selector = ".target-prompt__actions " \
                   "input[name='deck[goal_mode]'][value=session]"

        expect(rendered).to have_css(selector, visible: :all)
      end

      it "uses the target's goal on the progress bar" do
        get(deck_study_path(target_deck))

        expect(rendered).to have_text("0 / 11 studied")
      end

      it "picks the target date mode" do
        get(deck_study_path(target_deck))

        expect(rendered).to have_checked_field("Target date", visible: :all)
      end

      it "shows today's goal as worked out from the target" do
        get(deck_study_path(target_deck))

        expect(rendered).to have_text("Today: 11 cards")
      end

      it "offers to recalculate" do
        get(deck_study_path(target_deck))

        expect(rendered).to have_button("Recalculate", visible: :all)
      end

      it "submits the target date form in target mode" do
        get(deck_study_path(target_deck))
        selector = "#target_deck_goal_mode[value=target]"

        expect(rendered).to have_css(selector, visible: :all)
      end
    end

    context "when the deck has no round target" do
      it "picks the daily goal mode" do
        get(deck_study_path(create(:basic_card).deck))

        expect(rendered).to have_checked_field("Daily goal", visible: :all)
      end

      it "submits the daily goal form in session mode" do
        get(deck_study_path(create(:basic_card).deck))
        selector = "#session_deck_goal_mode[value=session]"

        expect(rendered).to have_css(selector, visible: :all)
      end

      it "shows the cards per session field" do
        get(deck_study_path(create(:basic_card).deck))

        expect(rendered).to have_field("Cards per session", visible: :all)
      end

      it "does not offer to recalculate" do
        get(deck_study_path(create(:basic_card).deck))

        expect(rendered).to have_no_button("Recalculate", visible: :all)
      end
    end

    context "when the deck has no goal" do
      def no_goal_deck
        deck = create(:deck, goal_mode: "none", study_goal: 1)
        create_list(:basic_card, 2, deck:, back: "Paris")
        deck
      end

      it "shows the count of cards studied" do
        get(deck_study_path(no_goal_deck))

        expect(rendered).to have_text("0 studied today")
      end

      it "offers to set a goal" do
        get(deck_study_path(no_goal_deck))

        expect(rendered).to have_button("set goal")
      end

      it "does not show a progress bar" do
        get(deck_study_path(no_goal_deck))

        expect(rendered).to have_no_css("progress")
      end

      it "picks the no goal mode" do
        get(deck_study_path(no_goal_deck))

        expect(rendered).to have_checked_field("No goal", visible: :all)
      end

      it "submits the no goal form in none mode" do
        get(deck_study_path(no_goal_deck))
        selector = "#none_deck_goal_mode[value=none]"

        expect(rendered).to have_css(selector, visible: :all)
      end

      it "keeps studying past the deck's study goal" do
        deck = no_goal_deck
        submit_answer(card: deck.cards.first, answer: "Paris")
        get(deck_study_path(deck))

        expect(rendered).to have_no_text("You've studied")
      end
    end

    context "when the goal is all due cards" do
      def due_deck
        deck = create(:deck, goal_mode: "due", study_goal: 1)
        create_list(:basic_card, 2, deck:, back: "Paris")
        create(:basic_card, :correct_today, deck:)
        deck
      end

      it "aims for every card due today" do
        get(deck_study_path(due_deck))

        expect(rendered).to have_css("progress[max='2'][value='0']")
      end

      it "picks the all due cards mode" do
        get(deck_study_path(due_deck))

        expect(rendered).to have_checked_field("All due cards", visible: :all)
      end

      it "keeps the goal as cards are answered" do
        deck = due_deck
        submit_answer(card: deck.cards.first, answer: "Paris")
        get(deck_study_path(deck))

        expect(rendered).to have_css("progress[max='2'][value='1']")
      end

      it "keeps studying past the deck's study goal" do
        deck = due_deck
        submit_answer(card: deck.cards.first, answer: "Paris")
        get(deck_study_path(deck))

        expect(rendered).to have_no_text("You've studied")
      end

      it "shows a full bar once nothing is due" do
        deck = create(:deck, goal_mode: "due")
        create(:basic_card, :correct_today, deck:)
        get(deck_study_path(deck))

        expect(rendered).to have_css("progress[max='1'][value='1']")
      end
    end

    context "when every card left is waiting" do
      it "says the next card is due tomorrow" do
        get(deck_study_path(waiting_deck))

        expect(rendered).to have_text("Next card due tomorrow.")
      end

      it "names the day a later card is due" do
        travel_to(Time.zone.local(2026, 12, 6, 12))
        card = create(:basic_card, :correct_today, correct_streak: 3)
        get(deck_study_path(card.deck))

        expect(rendered).to have_text("Next card due Sunday, December 13.")
      end

      it "links to the next deck under its goal" do
        deck = waiting_deck
        next_deck = create(:basic_card, deck: create(:deck, name: "Zebra")).deck
        get(deck_study_path(deck))

        expect(rendered)
          .to have_link("Next Deck", href: deck_study_path(next_deck))
      end

      it "leaves out Next Deck when no other deck has work today" do
        get(deck_study_path(waiting_deck))

        expect(rendered).to have_no_link("Next Deck")
      end

      it "links to all decks" do
        get(deck_study_path(waiting_deck))

        expect(rendered).to have_link("All Decks", href: decks_path)
      end

      it "offers to keep practicing" do
        deck = waiting_deck
        get(deck_study_path(deck))

        expect(rendered).to have_link(
          "Keep Practicing", href: deck_study_path(deck, practice: true)
        )
      end
    end

    context "when practicing" do
      it "says streaks won't change" do
        get(deck_study_path(waiting_deck, practice: true))

        expect(rendered).to have_text("Practice — streaks won't change")
      end

      it "studies the cards answered correctly today" do
        deck = waiting_deck
        get(deck_study_path(deck, practice: true))

        expect(rendered).to have_text(deck.cards.sole.front)
      end

      it "sends practice with each answer" do
        get(deck_study_path(waiting_deck, practice: true))

        field = ".study-answers-grid input[name='practice']"
        expect(rendered).to have_css(field, visible: :all)
      end

      it "sends practice with a typed answer" do
        deck = waiting_deck
        deck.cards.sole.update!(correct_streak: Deck::LEVELS - 1)
        get(deck_study_path(deck, practice: true))

        expect(rendered)
          .to have_css(".fuzzy-find input[name='practice']", visible: :all)
      end

      it "studies as usual while a card is left to study today" do
        card = create(:basic_card)
        get(deck_study_path(card.deck, practice: true))

        expect(rendered).to have_no_text("Practice —")
      end
    end

    context "when returning after reaching milestone" do
      it "shows milestone heading" do
        get(deck_study_path(complete_milestone_goal))

        expect(rendered).to have_text("You've studied 3 cards")
      end

      it "shows keep going link" do
        get(deck_study_path(complete_milestone_goal))

        expect(rendered).to have_link("Keep Going")
      end

      it "binds keep going to the k hotkey" do
        get(deck_study_path(complete_milestone_goal))

        expect(rendered).to have_css("a[data-hotkey='k']", text: "Keep Going")
      end

      it "links to the next deck under its goal" do
        next_deck = create(:basic_card, deck: create(:deck)).deck
        get(deck_study_path(complete_milestone_goal))

        expect(rendered)
          .to have_link("Next Deck", href: deck_study_path(next_deck))
      end

      it "shows a reset button when every deck met its goal" do
        get(deck_study_path(complete_milestone_goal))

        expect(rendered).to have_button("Reset All Goals")
      end

      it "shows done for now link" do
        get(deck_study_path(complete_milestone_goal))

        expect(rendered).to have_link("Done for Now")
      end

      it "does not mention tomorrow's goal without a round target" do
        get(deck_study_path(complete_milestone_goal))

        expect(rendered).to have_no_text("Your daily goal is now")
      end
    end

    context "when returning after reaching a target date's milestone" do
      # Four cards a step from finished, never seen: an introduction and
      # 1 / 0.7^4 answers each at the assumed hit rate, over two days.
      def met_target_deck
        deck = create(:deck, :with_target, target_date: 2.days.from_now.to_date)
        create_list(:basic_card, 4, deck:, correct_streak: Deck::LEVELS - 1)
        deck.study_days.create!(
          studied_on: Date.current, goal: 1, completed_count: 1,
        )
        deck
      end

      it "shows tomorrow's goal" do
        get(deck_study_path(met_target_deck))

        expect(rendered).to have_text("Your daily goal is now 11 cards.")
      end
    end

    it "prevents viewing another user's deck" do
      other_deck = create(:deck, user: create(:user))

      get(deck_study_path(other_deck))

      expect(response).to have_http_status(:not_found)
    end

    it "shows empty deck message when no cards to study" do
      get(deck_study_path(create(:deck)))

      expect(rendered).to have_css("h2", text: "No cards to study")
    end

    context "with the Read tab" do
      def own_deck
        deck = create(:reading_deck)
        create(:language_card, deck:)
        deck
      end

      # A deck over a list someone else owns, as a catalog add makes.
      def borrowed_deck
        word_list = create(:word_list, user: create(:user))
        deck = create(:reading_deck, word_list:)
        create(:language_card, deck:)
        deck
      end

      def finished_snippet(word_list, heading: nil, license: nil)
        source = word_list.source ||
          create(:source, word_list:, license: license || "all_rights_reserved")
        snippet = create(:snippet, source:, heading:, status: "finished")
        tokens = [{ "text" => "我", "sense_id" => create(:sense).id }]
        create(:snippet_sentence, snippet:, body: "我", tokens:)
        snippet
      end

      def let_in(deck, heading)
        snippet = finished_snippet(deck.word_list, heading:)
        create(:source_reader, source: snippet.source, user: deck.user)
      end

      it "shows it when the deck has snippets" do
        deck = own_deck
        finished_snippet(deck.word_list)

        get(deck_study_path(deck))

        expect(rendered).to have_field("Read", type: "radio")
      end

      it "shows the snippets' text" do
        deck = own_deck
        finished_snippet(deck.word_list, heading: "筷子")

        get(deck_study_path(deck))

        expect(rendered).to have_css(".reading-snippet h3", text: "筷子")
      end

      it "gives the text the study controls' font and size" do
        deck = own_deck
        finished_snippet(deck.word_list)

        get(deck_study_path(deck))

        controls = "[data-controller~='font'][data-controller~='text-size']"
        expect(rendered).to have_css(".study-page#{controls} .reading-snippet")
      end

      it "nudges between the tabs" do
        deck = own_deck
        finished_snippet(deck.word_list)

        get(deck_study_path(deck))

        nudge = "[data-controller~='tab-nudge']"
        expect(rendered).to have_css(".study-page#{nudge}")
      end

      it "marks the text with the page shown" do
        deck, sentence = two_page_deck
        create(:reading_place, user: deck.user, snippet_sentence: sentence)

        get(deck_study_path(deck))

        expect(rendered).to have_css(".reading-snippets[data-page='2']")
      end

      it "leaves out the nudge without the Read tab" do
        deck = own_deck

        get(deck_study_path(deck))

        expect(rendered).to have_no_css("[data-controller~='tab-nudge']")
      end

      it "hides it when the deck has no snippets" do
        deck = own_deck

        get(deck_study_path(deck))

        expect(rendered).to have_no_field("Read")
      end

      it "hides it when no snippet is finished" do
        deck = own_deck
        create(:snippet, word_list: deck.word_list)

        get(deck_study_path(deck))

        expect(rendered).to have_no_field("Read")
      end

      it "shows a shareable snippet over someone else's list" do
        deck = borrowed_deck
        finished_snippet(deck.word_list, license: "cc_by_sa", heading: "筷子")

        get(deck_study_path(deck))

        expect(rendered).to have_css(".reading-snippet h3", text: "筷子")
      end

      it "shows a snippet over someone else's list the user was let read" do
        deck = borrowed_deck
        let_in(deck, "孔乙己")

        get(deck_study_path(deck))

        expect(rendered).to have_css(".reading-snippet h3", text: "孔乙己")
      end

      it "hides it when no snippet over someone else's list may be shared" do
        deck = borrowed_deck
        finished_snippet(deck.word_list)

        get(deck_study_path(deck))

        expect(rendered).to have_no_field("Read")
      end

      it "opens the text on its first page" do
        deck, = two_page_deck

        get(deck_study_path(deck))

        expect(rendered).to have_css(".reading-snippet p", text: "我")
      end

      it "opens the text where the reader left off" do
        deck, sentence = two_page_deck
        create(:reading_place, user: deck.user, snippet_sentence: sentence)

        get(deck_study_path(deck))

        expect(rendered).to have_css(".reading-snippet p", text: "你")
      end

      it "opens on the first page at someone else's place" do
        deck, sentence = two_page_deck
        create(:reading_place, snippet_sentence: sentence)

        get(deck_study_path(deck))

        expect(rendered).to have_css(".reading-snippet p", text: "我")
      end

      it "leaves the text out of a study frame request" do
        deck = own_deck
        finished_snippet(deck.word_list)

        get(deck_study_path(deck), headers: { "Turbo-Frame" => "study" })

        expect(rendered).to have_no_css(".reading-snippets")
      end
    end
  end

  describe "demo mode" do
    def start_demo
      deck = create(:deck, user: create(:user), visibility: "public")
      create(:basic_card, deck:, front: "Q", back: "A")
      post(try_catalog_path(deck), params: { time_zone: "UTC" })
    end

    def submit_demo_answer(deck: Deck.last)
      card = deck.cards.first
      answers = ["A", "B", "C", "D"]
      params = {
        answer: {
          card_id: card.id,
          answer: "wrong",
          possible_answers: answers,
        },
      }
      patch(deck_study_path(deck), params:)
    end

    def wait_for_tomorrow(deck)
      deck.update!(round: 2)
      deck.cards.sole.update!(correct_streak: 1, last_correct_at: Time.current)
    end

    it "offers sign-up once every card left had its turn today" do
      start_demo
      wait_for_tomorrow(Deck.last)
      get(deck_study_path(Deck.last))

      expect(rendered).to have_link("Sign Up Free")
    end

    it "shows demo banner on the study page" do
      start_demo
      follow_redirect!

      expect(rendered).to have_css(".demo-banner")
    end

    def start_language_demo
      deck = create(:reading_deck, user: create(:user), visibility: "public")
      create(:language_card, deck:, front: "他", back: "he")
      post(try_catalog_path(deck), params: { time_zone: "UTC" })
    end

    it "links a language demo's banner to its map" do
      start_language_demo
      follow_redirect!

      expect(rendered.find(".demo-banner"))
        .to have_link("Mandarin map", href: section_decks_path("mandarin"))
    end

    it "gives a Basic demo's banner no map" do
      start_demo
      follow_redirect!

      expect(rendered.find(".demo-banner")).to have_no_link(text: /map/)
    end

    it "does not show demo banner after answering" do
      start_demo
      follow_redirect!
      submit_demo_answer

      expect(rendered).to have_no_css(".demo-banner")
    end

    it "does not show the edit card button after answering" do
      start_demo
      follow_redirect!
      submit_demo_answer

      expect(rendered).to have_no_button("Edit card")
    end

    context "when reaching the milestone" do
      def answer_all_pending(deck)
        deck.cards.reload.where(correct_streak: 0).find_each do |card|
          params = {
            answer: {
              card_id: card.id,
              answer: "A",
              possible_answers: ["A", "B", "C", "D"],
            },
          }
          patch(deck_study_path(deck), params:)
        end
      end

      def reach_demo_milestone
        guest_deck = Deck.last
        follow_redirect!
        guest_deck.update!(study_goal: 3)
        guest_deck.cards.first.update!(correct_streak: 0)
        create_list(:basic_card, 2, deck: guest_deck, back: "A")
        create(:basic_card, deck: guest_deck)
        answer_all_pending(guest_deck)
        get(deck_study_path(guest_deck))
      end

      it "shows sign up link" do
        start_demo
        reach_demo_milestone

        expect(rendered).to have_link("Sign Up Free")
      end

      it "does not show done for now link" do
        start_demo
        reach_demo_milestone

        expect(rendered).to have_no_link("Done for Now")
      end
    end
  end

  describe "#update in practice" do
    it "leaves a right answer's streak as it was" do
      card = waiting_deck.cards.sole
      practice_answer(card:, answer: "Paris")

      expect(card.reload.correct_streak).to eq(1)
    end

    it "resets the streak on a miss" do
      card = waiting_deck.cards.sole
      practice_answer(card:, answer: "London")

      expect(card.reload.correct_streak).to eq(0)
    end

    it "says streaks won't change" do
      practice_answer(card: waiting_deck.cards.sole, answer: "Paris")

      expect(rendered).to have_text("Practice — streaks won't change")
    end

    it "keeps practicing with the next card" do
      card = waiting_deck.cards.sole
      practice_answer(card:, answer: "Paris")

      path = deck_study_path(card.deck, exclude: card.id, practice: true)
      expect(rendered).to have_link("Next Card", href: path)
    end

    it "keeps practicing after a passed reading stage" do
      card = waiting_deck.cards.sole
      card.update!(reading: "pā lí")
      practice_answer(card:, answer: "pā lí", stage: "reading")

      expect(rendered).to have_text("Practice — streaks won't change")
    end
  end

  describe "#update" do
    it "increments completed counter when card becomes done" do
      card = create(:basic_card, back: "Paris", correct_streak: 0)
      create(:basic_card, deck: card.deck)
      submit_answer(card:, answer: "Paris")

      expect(rendered).to have_text("1 / 50 studied")
    end

    it "shows the level the card was asked at" do
      card = create(:basic_card, back: "Paris", correct_streak: 1)
      create(:basic_card, deck: card.deck)
      submit_answer(card:, answer: "Paris")

      expect(rendered).to have_css(".study-level", text: "Level 2")
    end

    it "offers the edit button on a flat-card deck" do
      card = create(:basic_card, back: "Paris")
      submit_answer(card:, answer: "London")

      expect(rendered).to have_button("Edit card")
    end

    it "omits the edit button on a language deck" do
      card = create(:language_card, back: "Paris")
      submit_answer(card:, answer: "London")

      expect(rendered).to have_no_button("Edit card")
    end

    it "offers to star the word on a language deck" do
      card = create(:language_card, front: "花", back: "flower")
      submit_answer(card:, answer: "London")

      expect(rendered).to have_button("Star 花")
    end

    it "offers to unstar a starred word" do
      card = create(:language_card, front: "花", back: "flower")
      create(:star, user: card.deck.user, headword: "花")
      submit_answer(card:, answer: "London")

      expect(rendered).to have_button("Unstar 花")
    end

    it "offers no star on a flat-card deck" do
      card = create(:basic_card, back: "Paris")
      submit_answer(card:, answer: "London")

      expect(rendered).to have_no_css(".card-star")
    end

    it "offers to flag the word on a language deck" do
      card = create(:language_card, front: "花", back: "flower")
      submit_answer(card:, answer: "London")

      expect(rendered).to have_button("Flag 花")
    end

    it "says a flag's note goes for review" do
      card = create(:language_card, front: "花", back: "flower")
      submit_answer(card:, answer: "London")

      expect(rendered).to have_button("Send for review")
    end

    it "shows a flagged word as flagged" do
      card = create(:language_card, front: "花", back: "flower")
      Flag.for_card(card, user: card.deck.user, note: "Off").save!
      submit_answer(card:, answer: "London")

      expect(rendered).to have_button("Flagged 花")
    end

    it "gives the flag the options the card showed" do
      card = create(:language_card, front: "花", back: "flower")
      submit_answer(card:, answer: "London")

      field = { type: :hidden, with: "Berlin" }
      expect(rendered).to have_field("answers[options][]", **field)
    end

    it "gives the flag the answer picked" do
      card = create(:language_card, front: "花", back: "flower")
      submit_answer(card:, answer: "London")

      field = { type: :hidden, with: "London" }
      expect(rendered).to have_field("answers[chosen]", **field)
    end

    it "gives the flag what was typed" do
      card = create(:language_card, front: "花", back: "flower")
      answer = { card_id: card.id, answer: "flower", typed: "flo" }
      patch(deck_study_path(card.deck), params: { answer: })

      field = { type: :hidden, with: "flo" }
      expect(rendered).to have_field("answers[typed]", **field)
    end

    it "offers no flag on a flat-card deck" do
      card = create(:basic_card, back: "Paris")
      submit_answer(card:, answer: "London")

      expect(rendered).to have_no_css(".card-flag")
    end

    it "sends the answered words' states for the Read tab" do
      card = create(:language_card, back: "Paris")
      submit_answer(card:, answer: "London")

      sender = word_states.sole
      states = JSON.parse(sender["data-word-states-states-value"])
      expect(states).to eq(Sense.sole.id.to_s => "missed")
    end

    it "sends no word states on a flat-card deck" do
      card = create(:basic_card, back: "Paris")
      submit_answer(card:, answer: "London")

      expect(word_states).to be_empty
    end

    context "when completed reaches milestone goal" do
      it "does not show the milestone prompt" do
        complete_milestone_goal

        expect(rendered).to have_no_text("You've studied 3 cards")
      end

      it "shows the next card link" do
        complete_milestone_goal

        expect(rendered).to have_link("Next Card")
      end

      it "adds complete class to completed bar" do
        complete_milestone_goal

        expect(rendered).to have_css(".session-progress-bar-complete")
      end

      it "shows milestone prompt after pressing next" do
        get(deck_study_path(complete_milestone_goal))

        expect(rendered).to have_text("You've studied 3 cards")
      end
    end

    it "stamps the deck's last studied time" do
      card = create(:basic_card, back: "Paris")
      create(:basic_card, deck: card.deck)

      expect { submit_answer(card:, answer: "Paris") }
        .to change_record(card.deck, :last_studied_at).from(nil)
    end

    it "stamps the deck's last studied time on an incorrect answer" do
      card = create(:basic_card, back: "Paris")
      create(:basic_card, deck: card.deck)

      expect { submit_answer(card:, answer: "London") }
        .to change_record(card.deck, :last_studied_at).from(nil)
    end

    it "counts a right answer toward the day's goal" do
      card = create(:basic_card, back: "Paris")
      create(:basic_card, deck: card.deck)
      submit_answer(card:, answer: "Paris")

      expect(rendered).to have_text("1 / 50 studied")
    end

    it "counts a wrong answer toward a daily goal" do
      card = create(:basic_card, back: "Paris")
      create(:basic_card, deck: card.deck)
      submit_answer(card:, answer: "London")

      expect(rendered).to have_text("1 / 50 studied")
    end

    it "counts no wrong answer toward all due cards" do
      deck = create(:deck, goal_mode: "due")
      card = create(:basic_card, deck:, back: "Paris")
      submit_answer(card:, answer: "London")

      expect(StudyDay.sole.completed_count).to eq(0)
    end

    it "leaves the deck's round alone" do
      deck = create(:deck)
      card = create(:basic_card, deck:, back: "Paris")

      expect { submit_answer(card:, answer: "Paris") }
        .not_to change_record(deck, :round)
    end

    context "when answer is correct" do
      it "increments correct count" do
        card = create(:basic_card, back: "Paris", correct_count: 0)

        expect { submit_answer(card:, answer: "Paris") }
          .to change_record(card, :correct_count).from(0).to(1)
      end

      it "increments correct streak" do
        card = create(:basic_card, back: "Paris", correct_streak: 0)

        expect { submit_answer(card:, answer: "Paris") }
          .to change_record(card, :correct_streak).from(0).to(1)
      end

      it "highlights the correct answer" do
        card = create(:basic_card, back: "Paris")
        create(:basic_card, deck: card.deck)
        submit_answer(card:, answer: "Paris")

        expect(rendered).to have_css(".answer-correct", text: "Paris")
      end

      it "fades the other answers" do
        card = create(:basic_card, back: "Paris")
        create(:basic_card, deck: card.deck)
        submit_answer(card:, answer: "Paris")

        expect(rendered).to have_css(".answer-faded", text: "London")
      end

      it "shows how far the card is toward finished" do
        card = create(:basic_card, back: "Paris", correct_streak: 0)
        create(:basic_card, deck: card.deck)
        submit_answer(card:, answer: "Paris")

        expect(rendered).to have_css(".answer-streak", text: "1/4")
      end

      it "shows no gloss beside the translation" do
        card = create(:basic_card, back: "Paris")
        create(:basic_card, deck: card.deck)
        submit_answer(card:, answer: "Paris")

        expect(rendered).to have_no_css(".answer-gloss")
      end

      it "fills one pip per correct answer in a row" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris", correct_streak: 0)
        create(:basic_card, deck:)
        submit_answer(card:, answer: "Paris")

        expect(rendered).to have_css(".streak-pip--filled", count: 1)
      end

      it "shows all pips filled when the card is finished" do
        deck = create(:deck)
        card = create(:basic_card, deck:, back: "Paris", correct_streak: 3)
        create(:basic_card, deck:, correct_streak: 0)
        submit_answer(card:, answer: "Paris")

        expect(rendered).to have_css(".streak-pip--filled", count: 4)
      end
    end

    context "when answer is incorrect" do
      it "resets correct streak" do
        card = create(:basic_card, back: "Paris", correct_streak: 5)

        expect { submit_answer(card:, answer: "London") }
          .to change_record(card, :correct_streak).to(0)
      end

      it "adds wrong answer to card" do
        card = create(:basic_card, back: "Paris")

        expect { submit_answer(card:, answer: "London") }
          .to change { card.reload.distractors }
          .from([]).to(["London"])
      end

      it "marks the wrong answer" do
        card = create(:basic_card, back: "Paris")
        submit_answer(card:, answer: "London")

        expect(rendered).to have_css(".answer-incorrect", text: "London")
      end

      it "reveals the correct answer" do
        card = create(:basic_card, back: "Paris")
        submit_answer(card:, answer: "London")

        expect(rendered).to have_css(".answer-correct", text: "Paris")
      end

      it "does not show streak pips" do
        deck = create(:deck, round: 2)
        card = create(:basic_card, deck:, back: "Paris")
        submit_answer(card:, answer: "London")

        expect(rendered).to have_no_css(".answer-streak")
      end

      it "shows the next card link" do
        card = create(:basic_card, back: "Paris")
        create(:basic_card, deck: card.deck)
        submit_answer(card:, answer: "London")

        expect(rendered).to have_link("Next Card")
      end
    end

    context "when the learner doesn't know" do
      # What the typed-answer form sends with nothing picked.
      def submit_unknown(card)
        answer = {
          card_id: card.id,
          answer: "",
          possible_answers: [""],
          typed: "",
        }
        patch(deck_study_path(card.deck), params: { answer: })
      end

      it "resets correct streak" do
        card = create(:basic_card, back: "Paris", correct_streak: 2)

        expect { submit_unknown(card) }
          .to change_record(card, :correct_streak).to(0)
      end

      it "adds no wrong answer to the card" do
        card = create(:basic_card, back: "Paris", correct_streak: 2)
        submit_unknown(card)

        expect(card.reload.distractors).to be_empty
      end

      it "shows only the correct answer" do
        card = create(:basic_card, back: "Paris", correct_streak: 2)
        submit_unknown(card)

        expect(rendered).to have_css(".answer-row", count: 1)
      end

      it "misses a language card's word" do
        card = create(:language_card, back: "flower", correct_streak: 2)

        expect { submit_unknown(card) }
          .to change { card.deck.card(card.id).correct_streak }.to(0)
      end
    end

    it "prevents updating another user's deck" do
      other_deck = create(:deck, user: create(:user))

      patch(deck_study_path(other_deck), params: { answer: {} })

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "for a music deck" do
    def music_deck(**attrs)
      create(:music_deck, ordered: true, **attrs)
    end

    def submit_music_window(deck, answer:)
      window = MusicStudy.new(deck: deck.reload).next_window
      patch(
        deck_study_path(deck),
        params: { answer: { card_ids: window.map(&:id), answer: } },
      )
    end

    def seed_notes(deck, notes)
      notes.each { |n| create(:music_card, deck:, back: n) }
    end

    it "renders the mic-driven study UI on #show" do
      deck = music_deck
      create(:music_card, deck:, back: "C4")

      get(deck_study_path(deck))

      expect(rendered).to have_css("[data-controller='music-study']")
    end

    it "has no study goal" do
      deck = music_deck
      create(:music_card, deck:, back: "C4")

      get(deck_study_path(deck))

      expect(rendered).to have_no_css(".session-progress-bar")
    end

    it "shows the deck's round" do
      deck = music_deck
      create(:music_card, deck:, back: "C4")

      get(deck_study_path(deck))

      expect(rendered).to have_css(".round-segments")
    end

    it "wires the wake-lock controller on the study frame" do
      deck = music_deck
      create(:music_card, deck:, back: "C4")

      get(deck_study_path(deck))

      expect(rendered).to have_css("turbo-frame[data-controller~='wake-lock']")
    end

    it "exposes the joined card window to Stimulus on #show" do
      deck = music_deck(round: 3)
      seed_notes(deck, ["C4", "E4", "G4"])
      get(deck_study_path(deck))

      expect(rendered)
        .to have_css("[data-music-study-sequence-value='C4,E4,G4']")
    end

    it "stamps the deck's last studied time" do
      deck = music_deck
      seed_notes(deck, ["C4", "E4"])

      expect { submit_music_window(deck, answer: "C4") }
        .to change_record(deck, :last_studied_at).from(nil)
    end

    it "renders the music-result UI after a correct answer" do
      deck = music_deck
      seed_notes(deck, ["C4", "E4"])

      submit_music_window(deck, answer: "C4")

      expect(rendered).to have_css(".music-study--result")
    end

    it "marks the outcome as correct after a correct answer" do
      deck = music_deck
      seed_notes(deck, ["C4", "E4"])

      submit_music_window(deck, answer: "C4")

      expect(rendered).to have_css(".music-study__outcome--correct")
    end

    it "shows the empty-state message when the deck has no cards" do
      get(deck_study_path(music_deck))

      expect(rendered).to have_css("h2", text: "No cards to study")
    end

    it "keeps studying past the deck's old study goal" do
      deck = music_deck(study_goal: 1)
      seed_notes(deck, ["C4", "E4"])
      submit_music_window(deck, answer: "C4")
      get(deck_study_path(deck))

      expect(rendered).to have_css("[data-controller='music-study']")
    end

    it "shows the round-complete UI when the last card is answered" do
      deck = music_deck
      create(:music_card, deck:, back: "C4")

      submit_music_window(deck, answer: "C4")

      expect(rendered).to have_css("h2", text: "Round 1 Complete!")
    end

    it "links to the next round from the round-complete UI" do
      deck = music_deck
      create(:music_card, deck:, back: "C4")

      submit_music_window(deck, answer: "C4")

      expect(rendered).to have_link("Continue to Round 2")
    end

    it "marks the outcome as incorrect after a wrong answer" do
      deck = music_deck
      seed_notes(deck, ["C4", "E4"])

      submit_music_window(deck, answer: "D4")

      expect(rendered).to have_css(".music-study__outcome--incorrect")
    end

    it "shows the demo banner in demo mode" do
      deck = create(:music_deck, user: create(:user), visibility: "public")
      create(:music_card, deck:, back: "C4")
      post(try_catalog_path(deck), params: { time_zone: "UTC" })
      follow_redirect!

      expect(rendered).to have_css(".demo-banner")
    end

    it "still renders the multiple-choice UI for non-music decks" do
      card = create(:basic_card)

      get(deck_study_path(card.deck))

      expect(rendered).to have_css(".study-answers-grid")
    end
  end

  describe "introducing a new word" do
    def introduce(card)
      answer = { card_id: card.id, answer: card.back, stage: "intro" }
      patch(deck_study_path(card.deck), params: { answer: })
    end

    it "shows a new word with its answer alone" do
      create(:basic_card, back: "Paris")
      get(deck_study_path(Deck.sole))

      expect(rendered.all(".answer-button").map(&:text)).to eq(["1Paris"])
    end

    it "tags the card as a new word" do
      create(:basic_card)
      get(deck_study_path(Deck.sole))

      expect(rendered).to have_css(".card-front__new", text: "New word")
    end

    it "tags no card that has been seen" do
      create(:basic_card, view_count: 1)
      get(deck_study_path(Deck.sole))

      expect(rendered).to have_no_css(".card-front__new")
    end

    it "sends the answer as an introduction" do
      create(:basic_card)
      get(deck_study_path(Deck.sole))

      expect(rendered)
        .to have_field("answer[stage]", type: :hidden, with: "intro")
    end

    it "goes on to the next card" do
      card = create(:basic_card, front: "France")
      create(:basic_card, deck: card.deck, front: "Spain")
      introduce(card)

      expect(rendered).to have_css(".card-front", text: "Spain")
    end

    it "counts toward a daily goal" do
      card = create(:basic_card)
      introduce(card)

      expect(rendered).to have_text("1 / 50 studied")
    end

    it "counts nothing toward all due cards" do
      card = create(:basic_card, deck: create(:deck, goal_mode: "due"))
      introduce(card)

      expect(StudyDay.sole.completed_count).to eq(0)
    end

    it "sends the word's state for the Read tab" do
      card = create(:language_card)
      introduce(card)

      states = JSON.parse(word_states.sole["data-word-states-states-value"])
      expect(states).to eq(Sense.sole.id.to_s => "missed")
    end

    it "sends no word states on a flat-card deck" do
      introduce(create(:basic_card))

      expect(word_states).to be_empty
    end
  end

  describe "reading stage" do
    # A level 2 card, whose reading is asked first.
    def reading_card(**attrs)
      create(:basic_card, reading: "liǎng", correct_streak: 1, **attrs)
    end

    def submit_reading(card:, answer:)
      answer_params = {
        card_id: card.id,
        answer:,
        stage: "reading",
        possible_answers: ["liǎng", "sān"],
      }
      patch(deck_study_path(card.deck), params: { answer: answer_params })
    end

    it "asks for the reading first at level 2" do
      card = reading_card
      get(deck_study_path(card.deck))

      expect(rendered).to have_text("Pick the reading")
    end

    it "offers the reading as an answer option" do
      card = reading_card
      get(deck_study_path(card.deck))

      expect(rendered).to have_css(".answer-button", text: "liǎng")
    end

    it "asks for the reading by typing at level 4" do
      card = reading_card(correct_streak: Study::FUZZY_READING_LEVEL - 1)
      get(deck_study_path(card.deck))

      expect(rendered).to have_text("Type the reading")
    end

    it "submits the typed reading as the reading stage" do
      card = reading_card(correct_streak: Study::FUZZY_READING_LEVEL - 1)
      get(deck_study_path(card.deck))

      expect(rendered)
        .to have_field("answer[stage]", type: :hidden, with: "reading")
    end

    it "skips the gate when the card has no reading" do
      card = reading_card(reading: nil)
      get(deck_study_path(card.deck))

      expect(rendered).to have_no_text("Pick the reading")
    end

    context "when the reading is answered correctly" do
      it "renders the translation question for the same card" do
        card = reading_card(front: "两", back: "two")
        submit_reading(card:, answer: "liǎng")

        expect(rendered).to have_css(".card-front", text: "两")
      end

      it "offers the translation as an answer option" do
        card = reading_card(back: "two")
        submit_reading(card:, answer: "liǎng")

        expect(rendered).to have_css(".answer-button", text: "two")
      end

      it "shows the confirmed reading under the character" do
        card = reading_card(back: "two")
        submit_reading(card:, answer: "liǎng")

        expect(rendered).to have_css("#card-reading", text: "liǎng")
      end

      it "no longer asks for the reading" do
        card = reading_card(back: "two")
        submit_reading(card:, answer: "liǎng")

        expect(rendered).to have_no_text("Pick the reading")
      end

      it "does not change the correct streak" do
        card = reading_card(correct_streak: 1)

        expect { submit_reading(card:, answer: "liǎng") }
          .to not_change_record(card, :correct_streak)
      end
    end

    context "when the reading is answered incorrectly" do
      it "reveals the correct reading" do
        card = reading_card
        submit_reading(card:, answer: "sān")

        expect(rendered).to have_css(".answer-correct", text: "liǎng")
      end

      it "marks the wrong reading" do
        card = reading_card
        submit_reading(card:, answer: "sān")

        expect(rendered).to have_css(".answer-incorrect", text: "sān")
      end

      it "shows the translation on the correct reading" do
        card = reading_card(back: "two")
        submit_reading(card:, answer: "sān")

        expect(rendered)
          .to have_css(".answer-correct .answer-gloss", text: "two")
      end

      it "resets the correct streak" do
        card = reading_card(correct_streak: 1)

        expect { submit_reading(card:, answer: "sān") }
          .to change_record(card, :correct_streak).from(1).to(0)
      end

      it "does not record the wrong reading as a distractor" do
        card = reading_card

        expect { submit_reading(card:, answer: "sān") }
          .to(not_change { card.reload.distractors })
      end

      it "shows the next card link" do
        card = reading_card
        submit_reading(card:, answer: "sān")

        expect(rendered).to have_link("Next Card")
      end
    end
  end

  describe "reading" do
    it "renders the card reading after answering" do
      card = create(:basic_card, back: "two", reading: "liǎng")
      submit_answer(card:, answer: "wrong")

      expect(rendered).to have_css("#card-reading", text: "liǎng")
    end

    it "does not render a reading before answering" do
      card = create(:basic_card, reading: "liǎng")
      get(deck_study_path(card.deck))

      expect(rendered).to have_no_css("#card-reading")
    end
  end

  context "when not authenticated" do
    it "redirects #show to sign in" do
      delete(session_path)
      get(deck_study_path(create(:deck)))

      expect(response).to redirect_to(new_session_path)
    end

    it "redirects #update to sign in" do
      delete(session_path)
      patch(deck_study_path(create(:deck)), params: { answer: {} })

      expect(response).to redirect_to(new_session_path)
    end
  end
end
