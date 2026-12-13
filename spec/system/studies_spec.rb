# frozen_string_literal: true

RSpec.describe "studying a deck" do
  def fuzzy_input
    find("input[data-fuzzy-find-target='input']")
  end

  # Level 3 cards, asked by typing.
  def visit_fuzzy_deck(*card_attrs)
    deck = create(:deck, user: default_user)
    card_attrs = [{}] if card_attrs.empty?
    card_attrs.each do |attrs|
      create(:basic_card, deck:, correct_streak: 2, **attrs)
    end
    sign_in(default_user)
    visit(deck_study_path(deck))
  end

  it "shows empty deck message when no cards to study" do
    sign_in(default_user)
    visit(deck_study_path(default_deck))

    expect(page).to have_text("No cards to study")
  end

  def visit_new_words
    deck = create(:deck, user: default_user)
    create(:basic_card, deck:, front: "France", back: "Paris")
    create(:basic_card, deck:, front: "Spain", back: "Madrid")
    sign_in(default_user)
    visit(deck_study_path(deck))
  end

  it "introduces a new word and moves on with the 1 hotkey" do
    visit_new_words
    expect(page).to have_css(".card-front", text: "France")

    find("body").send_keys("1")

    expect(page).to have_css(".card-front", text: "Spain")
  end

  def reach_milestone
    deck = create(:deck, user: default_user, study_goal: 1)
    create_list(:basic_card, 2, deck:, back: "Paris", view_count: 1)
    sign_in(default_user)
    visit(deck_study_path(deck))
    click_on("Paris", match: :first)
    click_on("Next Card")
    find(".session-milestone")
  end

  it "keeps going past the milestone when the k hotkey is pressed" do
    reach_milestone
    expect(page).to have_text("You've completed 1 cards")

    find("body").send_keys("k")

    expect(page).to have_no_text("You've completed 1 cards")
  end

  it "moves to the next deck when the space hotkey is pressed" do
    next_deck = create(:deck, user: default_user, name: "Next Up")
    create(:basic_card, deck: next_deck)
    reach_milestone

    find("body").send_keys(:space)

    expect(page).to have_css("h1", text: "Next Up")
  end

  def switch_to_no_goal
    visit_deck_with_goal_of_one
    click_on("1", class: "milestone-goal-trigger")
    choose("No goal")
    within(".edit-card__goal-form--none") { click_on("Save") }
  end

  def visit_deck_with_goal_of_one
    deck = create(:deck, user: default_user, study_goal: 1)
    create_list(:basic_card, 2, deck:, back: "Paris", view_count: 1)
    sign_in(default_user)
    visit(deck_study_path(deck))
  end

  it "keeps studying without a milestone after switching to no goal" do
    switch_to_no_goal
    click_on("Paris", match: :first)
    click_on("Next Card")

    expect(page).to have_text("1 completed")
    expect(page).to have_no_text("You've completed")
  end

  context "with example sentences on a card" do
    def visit_card_with_example
      create(
        :basic_card,
        deck: default_deck,
        back: "Paris",
        example_front: "Je vis à Paris.",
        example_back: "I live in Paris.",
        view_count: 1,
      )
      sign_in(default_user)
      visit(deck_study_path(default_deck))
    end

    it "shows the example when toggled after answering" do
      visit_card_with_example
      click_on("Paris")
      click_on("example")

      expect(page).to have_text("Je vis à Paris.")
      expect(page).to have_text("I live in Paris.")
    end

    it "keeps the example hidden until toggled" do
      visit_card_with_example
      click_on("Paris")

      expect(page).to have_css(".study-example__toggle")
      expect(page).to have_no_text("Je vis à Paris.")
    end

    it "hides the example again with the close button" do
      visit_card_with_example
      click_on("Paris")
      click_on("example")
      click_on("Close example")

      expect(page).to have_no_text("Je vis à Paris.")
    end

    it "toggles the example with the x hotkey" do
      visit_card_with_example
      click_on("Paris")
      expect(page).to have_css(".study-example__toggle")

      find("body").send_keys("x")

      expect(page).to have_text("Je vis à Paris.")
    end

    it "does not show the example before answering" do
      visit_card_with_example

      expect(page).to have_no_text("Je vis à Paris.")
    end
  end

  it "does not render an example toggle when the card has no example" do
    create(:basic_card, deck: default_deck, back: "Paris")
    answer_first_card("Paris")

    expect(page).to have_no_css(".study-example__toggle")
  end

  def answer_first_card(answer)
    sign_in(default_user)
    visit(deck_study_path(default_deck))
    click_on(answer)
  end

  context "when a card is at level 3" do
    it "hides the multiple choice keyboard hint" do
      visit_fuzzy_deck

      expect(fuzzy_input).to be_present
      expect(page).to have_no_text("Press 1-5 to answer")
    end

    it "filters answers as the user types" do
      visit_fuzzy_deck({ back: "Paris" }, { back: "Berlin" })
      fuzzy_input.fill_in(with: "pa")

      expect(page).to have_button("Paris")
      expect(page).to have_no_button("Berlin")
    end

    it "submits an answer when the user clicks a suggestion" do
      visit_fuzzy_deck(back: "Paris")
      fuzzy_input.fill_in(with: "pa")
      click_on("Paris")

      expect(page).to have_css("#correct-answer-text", text: "Paris")
    end

    it "submits the typed answer when the user presses Enter" do
      visit_fuzzy_deck(back: "Paris")
      fuzzy_input.fill_in(with: "pa")
      fuzzy_input.send_keys(:enter)

      expect(page).to have_css("#correct-answer-text", text: "Paris")
    end

    it "shows a 'no matches' message when nothing matches the input" do
      visit_fuzzy_deck(back: "Paris")
      fuzzy_input.fill_in(with: "xyz")

      expect(page).to have_text("No matches")
    end

    it "reveals the answer when the user doesn't know" do
      visit_fuzzy_deck(back: "Paris")
      click_on("I don't know")

      expect(page).to have_css("#correct-answer-text", text: "Paris")
    end

    it "reveals the answer when the user presses Escape" do
      visit_fuzzy_deck(back: "Paris")
      fuzzy_input.send_keys(:escape)

      expect(page).to have_css("#correct-answer-text", text: "Paris")
    end
  end

  # A card with a reading at the given streak, beside a finished one.
  def visit_reading_card(correct_streak:)
    deck = create(:deck, user: default_user)
    two = { front: "两", back: "two", reading: "liǎng" }
    create(:basic_card, deck:, correct_streak:, **two)
    create(:basic_card, :done, deck:, back: "three", reading: "sān")
    sign_in(default_user)
    visit(deck_study_path(deck))
  end

  context "when a card has a reading at level 4" do
    def visit_fuzzy_reading_deck = visit_reading_card(correct_streak: 3)

    def type_and_pick(text, answer)
      fuzzy_input.fill_in(with: text)
      click_on(answer)
      expect(page).to have_no_button(answer)
    end

    it "asks the translation of the same card once the reading is typed" do
      visit_fuzzy_reading_deck
      type_and_pick("li", "liǎng")

      expect(page).to have_css("#card-reading", text: "liǎng")
    end

    it "completes the card through both stages" do
      visit_fuzzy_reading_deck
      type_and_pick("li", "liǎng")
      type_and_pick("tw", "two")

      expect(page).to have_css("#correct-answer-text", text: "two")
    end
  end

  context "when a card has a reading at level 2" do
    def visit_reading_deck = visit_reading_card(correct_streak: 1)

    it "asks the translation of the same card once the reading is picked" do
      visit_reading_deck
      expect(page).to have_text(/pick the reading/i)

      click_on("liǎng")

      expect(page).to have_css(".card-front", text: "两")
      expect(page).to have_css("#card-reading", text: "liǎng")
    end

    it "completes the card through both stages" do
      visit_reading_deck
      click_on("liǎng")
      click_on("two")

      expect(page).to have_css("#correct-answer-text", text: "two")
    end

    it "reveals the correct reading after a miss" do
      visit_reading_deck
      click_on("sān")

      expect(page).to have_css(".answer-correct", text: "liǎng")
    end
  end
end
