# frozen_string_literal: true

RSpec.describe "study font" do
  def hanzi_cards
    {
      "他" => "he; him",
      "你" => "you",
      "我" => "I; me",
      "好" => "good",
      "水" => "water",
    }
  end

  def visit_hanzi_study_page
    deck = create(:reading_deck, user: default_user)
    hanzi_cards.each do |front, back|
      create(:language_card, deck:, front:, back:, view_count: 1)
    end
    sign_in(default_user)
    visit(deck_study_path(deck))
    deck
  end

  def visit_latin_study_page
    deck = create(:deck, user: default_user)
    create_list(:basic_card, 5, deck:)
    sign_in(default_user)
    visit(deck_study_path(deck))
    deck
  end

  def open_menu
    click_on("Font")
  end

  def pick_font(font)
    within(".study-menu__panel") { find("[data-font='#{font}']").click }
  end

  it "applies the hei default on a hanzi deck" do
    visit_hanzi_study_page

    expect(page).to have_css(".study-page[data-font='hei']")
  end

  it "applies a font picked from the menu" do
    visit_hanzi_study_page
    open_menu

    pick_font("kai")

    expect(page).to have_css(".study-page[data-font='kai']")
  end

  it "applies the semantic radicals font" do
    visit_hanzi_study_page
    open_menu

    pick_font("semantic")

    expect(page).to have_css(".study-page[data-font='semantic']")
  end

  it "persists the selected font across page reloads" do
    deck = visit_hanzi_study_page
    open_menu
    pick_font("song")

    visit(deck_study_path(deck))

    expect(page).to have_css(".study-page[data-font='song']")
  end

  def pick_random_and_read_font
    open_menu
    pick_font("random")
    find(".study-page")["data-font"]
  end

  it "keeps the rolled font while answering a card" do
    visit_hanzi_study_page
    asked = pick_random_and_read_font

    first(".answer-button").click

    expect(page).to have_css(".study-page[data-font='#{asked}'] .answer-row")
  end

  it "offers no font menu on a deck without hanzi" do
    visit_latin_study_page

    expect(page).to have_no_button("Font")
  end

  it "does not tag the study frame with a font on a deck without hanzi" do
    visit_latin_study_page

    expect(page).to have_css(".study-frame")
    expect(page).to have_no_css(".study-page[data-font]")
  end
end
