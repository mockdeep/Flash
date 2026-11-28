# frozen_string_literal: true

require "rails_helper"

RSpec.describe StarredWordsController do
  def star_flower
    entry = create(:entry, headword: "花", reading: "huā")
    sense = create(:sense, entry:, gloss: "flower")
    create(:star, user: default_user, headword: "花")
    deck = create(:reading_deck)
    create(:sense_membership, word_list: deck.word_list, sense:)
    sense
  end

  def sentence_using(sense)
    tokens = [{ "text" => "红" }, { "text" => "花", "sense_id" => sense.id }]
    create(:snippet_sentence, tokens:, body: "红花")
  end

  describe "#show" do
    it "shows the starred headword" do
      login_as(default_user)
      star_flower

      get(section_starred_path("mandarin"))

      expect(rendered).to have_css("h2", text: "花")
    end

    it "shows each entry with its reading" do
      login_as(default_user)
      star_flower

      get(section_starred_path("mandarin"))

      expect(rendered).to have_css(".starred-word__term", text: "花huā")
    end

    def star_house
      entry = create(:entry, language: "pt", headword: "casa", article: "a")
      create(:sense, entry:)
      create(:star, user: default_user, language: "pt", headword: "casa")
      create(:reading_deck, language: "pt")
    end

    it "shows a word with no reading by its term" do
      login_as(default_user)
      star_house

      get(section_starred_path("portuguese"))

      expect(rendered).to have_css(".starred-word__term", exact_text: "a casa")
    end

    it "shows each meaning" do
      login_as(default_user)
      star_flower

      get(section_starred_path("mandarin"))

      expect(rendered).to have_css(".starred-word__gloss", text: "flower")
    end

    it "offers to unstar the word" do
      login_as(default_user)
      star_flower

      get(section_starred_path("mandarin"))

      expect(rendered).to have_button("Unstar 花")
    end

    it "marks the word in its example sentences" do
      login_as(default_user)
      sentence_using(star_flower)

      get(section_starred_path("mandarin"))

      expect(rendered).to have_css(".starred-word__example mark", text: "花")
    end

    it "says when nothing is starred" do
      login_as(default_user)
      create(:reading_deck)

      get(section_starred_path("mandarin"))

      expect(rendered).to have_text("No starred words yet.")
    end

    it "is not found for a section with no reading map" do
      login_as(default_user)

      get(section_starred_path("basic"))

      expect(response).to have_http_status(:not_found)
    end

    it "is not found for a language the user can't see" do
      login_as(default_user)

      get(section_starred_path("klingon"))

      expect(response).to have_http_status(:not_found)
    end

    it "sends a guest to log in" do
      login_as(create(:user, role: "guest"))

      get(section_starred_path("mandarin"))

      expect(response).to redirect_to(new_session_path)
    end
  end
end
