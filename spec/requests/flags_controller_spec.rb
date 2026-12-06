# frozen_string_literal: true

require "rails_helper"

RSpec.describe FlagsController do
  # A stream's content sits in a <template>, which Capybara doesn't search.
  def streamed
    template = Nokogiri::HTML5.fragment(response.body).at_css("template")
    Capybara.string(template.inner_html)
  end

  def flower_card
    deck = create(:reading_deck, user: default_user)
    create(:language_card, deck:, front: "花", back: "flower")
  end

  def shown = { options: ["flower", "tree"], correct: "flower", chosen: "tree" }

  def flag_card(card, note: "Means to spend here", answers: shown)
    params = { card_id: card.id, note:, answers: }
    post(deck_flags_path(card.deck), params:, as: :turbo_stream)
  end

  def sentence_in(deck)
    sense = create(:sense, gloss: "flower")
    snippet = create(:snippet, source: deck.source)
    tokens = [{ "text" => "红" }, { "text" => "花", "sense_id" => sense.id }]
    create(:snippet_sentence, snippet:, tokens:, body: "红花")
  end

  def text_deck
    source = create(:source)
    create(:reading_deck, user: default_user, word_list: source.word_list)
  end

  def flag_word(deck, sentence, note: "Off", lookup: "lookup-3")
    params = { lookup:, sentence_id: sentence.id, token_index: 1, note: }
    post(deck_flags_path(deck), params:, as: :turbo_stream)
  end

  describe "#create from a card" do
    it "flags the card's entry" do
      login_as(default_user)

      flag_card(flower_card)

      expect(default_user.flags.sole.entry.headword).to eq("花")
    end

    it "keeps the note" do
      login_as(default_user)

      flag_card(flower_card)

      expect(default_user.flags.sole.note).to eq("Means to spend here")
    end

    it "keeps the answers the card showed" do
      login_as(default_user)

      flag_card(flower_card)

      expect(default_user.flags.sole.answers).to eq(shown.as_json)
    end

    it "takes a flag without answers" do
      login_as(default_user)
      card = flower_card
      params = { card_id: card.id, note: "Off" }

      post(deck_flags_path(card.deck), params:, as: :turbo_stream)

      expect(default_user.flags.sole.answers).to be_nil
    end

    it "refuses answers that aren't a card's" do
      login_as(default_user)

      flag_card(flower_card, answers: "flower")

      expect(response).to have_http_status(:bad_request)
    end

    it "swaps in the flagged card flag" do
      login_as(default_user)

      flag_card(flower_card)

      expect(streamed).to have_button("Flagged 花")
    end

    it "refuses a blank note" do
      login_as(default_user)

      flag_card(flower_card, note: " ")

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "keeps one open flag when the card is flagged twice" do
      login_as(default_user)
      card = flower_card
      flag_card(card)

      expect { flag_card(card) }.not_to change(Flag, :count)
    end

    it "refuses another learner's deck" do
      login_as(default_user)
      deck = create(:reading_deck, user: create(:user))
      card = create(:language_card, deck:, front: "花", back: "flower")

      flag_card(card)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "#create from the Read tab" do
    it "flags the word's sense" do
      login_as(default_user)
      deck = text_deck
      sentence = sentence_in(deck)

      flag_word(deck, sentence)

      expect(default_user.flags.sole.sense.gloss).to eq("flower")
    end

    it "keeps the word's place" do
      login_as(default_user)
      sentence = sentence_in(deck = text_deck)

      flag_word(deck, sentence)

      place = { snippet_sentence: sentence, token_index: 1 }
      expect(default_user.flags.sole).to have_attributes(place)
    end

    it "thanks the learner in a fresh form" do
      login_as(default_user)
      deck = text_deck

      flag_word(deck, sentence_in(deck))

      expect(streamed).to have_css("#lookup-3-flag-form", text: "Thanks!")
    end

    it "keeps the word in the fresh form" do
      login_as(default_user)
      sentence = sentence_in(deck = text_deck)

      flag_word(deck, sentence)

      field = { type: :hidden, with: sentence.id }
      expect(streamed).to have_field("sentence_id", **field)
    end

    it "says why a flag wasn't taken" do
      login_as(default_user)
      sentence = sentence_in(deck = text_deck)
      flag_word(deck, sentence)

      flag_word(deck, sentence)

      expect(streamed).to have_text("You've already flagged this word")
    end

    it "refuses a sentence from another text" do
      login_as(default_user)
      deck = text_deck

      flag_word(deck, sentence_in(text_deck))

      expect(response).to have_http_status(:not_found)
    end

    it "refuses a lookup that isn't one" do
      login_as(default_user)
      deck = text_deck

      flag_word(deck, sentence_in(deck), lookup: "x\" onclick=\"y")

      expect(response).to have_http_status(:bad_request)
    end
  end

  def withdraw_from(card, **)
    params = { deck_id: card.deck.id, card_id: card.id, ** }
    delete(flag_path(Flag.sole), params:, as: :turbo_stream)
  end

  describe "#destroy" do
    it "withdraws the flag" do
      login_as(default_user)
      flag = create(:flag, user: default_user)

      expect { delete(flag_path(flag)) }.to delete_record(flag)
    end

    it "goes back to the language's flags" do
      login_as(default_user)
      flag = create(:flag, user: default_user)

      delete(flag_path(flag))

      expect(response).to redirect_to(section_flags_path("mandarin"))
    end

    it "swaps the card's flag back from the card" do
      login_as(default_user)
      flag_card(card = flower_card)
      params = { deck_id: card.deck.id, card_id: card.id }

      delete(flag_path(Flag.sole), params:, as: :turbo_stream)

      expect(streamed).to have_button("Flag 花")
    end

    it "keeps the card's answers in the swapped-back form" do
      login_as(default_user)
      flag_card(card = flower_card)

      withdraw_from(card, answers: shown)

      field = { type: :hidden, with: "tree" }
      expect(streamed).to have_field("answers[chosen]", **field)
    end

    it "keeps a resolved flag" do
      login_as(default_user)
      flag = create(:flag, user: default_user, resolved_at: Time.current)

      delete(flag_path(flag))

      expect(response).to have_http_status(:not_found)
    end

    it "keeps another learner's flag" do
      login_as(default_user)
      flag = create(:flag)

      delete(flag_path(flag))

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "#index" do
    def flag_flower(**)
      entry = create(:entry, headword: "花", reading: "huā")
      create(:reading_deck, user: default_user)
      create(:flag, user: default_user, entry:, gloss: "flower", **)
    end

    it "shows the flagged word" do
      login_as(default_user)
      flag_flower

      get(section_flags_path("mandarin"))

      expect(rendered).to have_css("h2", text: "花")
    end

    it "shows the note" do
      login_as(default_user)
      flag_flower(note: "Means to spend")

      get(section_flags_path("mandarin"))

      expect(rendered).to have_css(".flag__note", text: "Means to spend")
    end

    it "shows how a resolved flag was settled" do
      login_as(default_user)
      flag_flower(resolved_at: Time.current, resolution: "Split in two")

      get(section_flags_path("mandarin"))

      expect(rendered).to have_css(".flag__resolution", text: "Split in two")
    end

    it "offers to withdraw an open flag" do
      login_as(default_user)
      flag_flower

      get(section_flags_path("mandarin"))

      expect(rendered).to have_button("Withdraw")
    end

    it "marks the right answer the card showed" do
      login_as(default_user)
      flag_flower(answers: shown)

      get(section_flags_path("mandarin"))

      expect(rendered).to have_css(".flag__answer--correct", text: "flower")
    end

    it "marks the answer picked" do
      login_as(default_user)
      flag_flower(answers: shown)

      get(section_flags_path("mandarin"))

      expect(rendered).to have_css(".flag__answer--chosen", text: "tree")
    end

    it "shows the other options plain" do
      login_as(default_user)
      flag_flower(answers: { options: ["flower", "tree", "sky"] })

      get(section_flags_path("mandarin"))

      expect(rendered).to have_css(".flag__answer", exact_text: "sky")
    end

    it "shows what was typed" do
      login_as(default_user)
      flag_flower(answers: { typed: "flo" })

      get(section_flags_path("mandarin"))

      expect(rendered).to have_css(".flag__typed", text: "You typed: flo")
    end

    it "shows the sentence a word was flagged in" do
      login_as(default_user)
      deck = text_deck
      flag_word(deck, sentence_in(deck))

      get(section_flags_path("mandarin"))

      expect(rendered).to have_css("q mark", text: "花")
    end

    it "leaves out another learner's flags" do
      login_as(default_user)
      create(:reading_deck, user: default_user)
      create(:flag)

      get(section_flags_path("mandarin"))

      expect(rendered).to have_text("No flagged words yet")
    end

    it "is a 404 for a section that isn't a language" do
      login_as(default_user)

      get(section_flags_path("basic"))

      expect(response).to have_http_status(:not_found)
    end
  end
end
