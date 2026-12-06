# frozen_string_literal: true

require "rails_helper"

RSpec.describe WordListDecksController do
  def login_admin
    create(:user, :admin).tap { |admin| login_as(admin) }
  end

  def public_list = create(:word_list, visibility: "public")

  def guest = User.find_by!(role: "guest")

  describe "#create" do
    it "starts a list for a member" do
      login_as(default_user)
      list = public_list

      post(word_list_deck_path(list))

      expect(default_user.decks.sole.word_list).to eq(list)
    end

    it "starts a visitor as a guest" do
      post(word_list_deck_path(public_list), params: { time_zone: "UTC" })

      expect(guest).to be_present
    end

    it "gives a visitor's guest a deck over the list" do
      list = public_list

      post(word_list_deck_path(list), params: { time_zone: "UTC" })

      expect(Deck.sole).to have_attributes(user: guest, word_list: list)
    end

    it "starts a visitor's demo" do
      post(word_list_deck_path(public_list), params: { time_zone: "UTC" })

      expect(session[:demo]).to be(true)
    end

    it "opens a visitor's study page" do
      post(word_list_deck_path(public_list), params: { time_zone: "UTC" })

      expect(response).to redirect_to(deck_study_path(Deck.sole))
    end

    it "adds a guest's next list to the same guest" do
      post(word_list_deck_path(public_list), params: { time_zone: "UTC" })

      post(word_list_deck_path(public_list))

      expect(guest.decks.count).to eq(2)
    end

    it "is not found for a private list a visitor can't see" do
      post(word_list_deck_path(create(:word_list)))

      expect(response).to have_http_status(:not_found)
    end

    it "is not found for a list the user can't see" do
      login_admin

      post(word_list_deck_path(create(:word_list)))

      expect(response).to have_http_status(:not_found)
    end

    it "makes a deck over the whole of a list with no source" do
      admin = login_admin
      list = public_list

      post(word_list_deck_path(list))

      expect(admin.decks.sole).to have_attributes(word_list: list)
    end

    it "opens the deck's study page" do
      admin = login_admin

      post(word_list_deck_path(public_list))

      expect(response).to redirect_to(deck_study_path(admin.decks.sole))
    end

    it "opens the deck the user already has" do
      admin = login_admin
      deck = create(:reading_deck, user: admin, word_list: public_list)

      post(word_list_deck_path(deck.word_list))

      expect(response).to redirect_to(deck_study_path(deck))
    end
  end
end
