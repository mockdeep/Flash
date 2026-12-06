# frozen_string_literal: true

RSpec.describe DecksController do
  describe "#index" do
    it "renders the empty state when user has no decks" do
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_text("No Decks Yet")
    end

    it "renders the deck rail when user has decks" do
      login_as(default_user)
      create(:deck, user: default_user, name: "My Test Deck")

      get(decks_path)

      expect(rendered).to have_text("My Test Deck")
    end

    it "translates a rail card's title" do
      login_as(default_user)
      deck = create(:reading_deck, user: default_user)
      create(:source, word_list: deck.word_list, title_translation: "Spring")

      get(decks_path)

      expect(rendered).to have_css(".rail-title .translation", text: "Spring")
    end

    it "titles a rail card for a deck without a word_list" do
      login_as(default_user)
      create(:deck, user: default_user, name: "Flat Deck", word_list: nil)

      get(decks_path)

      expect(rendered).to have_link("Flat Deck")
    end

    it "titles a rail card for a language deck with its list's name" do
      login_as(default_user)
      create(:reading_deck, name: "HSK 1")

      get(decks_path)

      expect(rendered).to have_link("HSK 1")
    end

    it "groups language decks under their language" do
      login_as(default_user)
      create(:reading_deck, language: "pt")

      get(decks_path)

      expect(rendered).to have_css("h2", text: "Portuguese")
    end

    it "links a language's rail to its reading map" do
      login_as(default_user)
      create(:reading_deck, language: "pt")

      get(decks_path)

      expect(rendered)
        .to have_link("Map", href: section_decks_path("portuguese"))
    end

    it "links no map from the Basic rail" do
      login_as(default_user)
      create(:deck)

      get(decks_path)

      expect(rendered).to have_no_link("Map")
    end

    def portuguese_deck_with_star(language)
      login_as(default_user)
      create(:reading_deck, language: "pt")
      create(:star, user: default_user, language:)
    end

    it "links a language's rail to its starred words once one is starred" do
      portuguese_deck_with_star("pt")

      get(decks_path)

      href = section_starred_path("portuguese")
      expect(rendered).to have_link("★ Starred", href:)
    end

    it "links no starred words before a word in the language is starred" do
      portuguese_deck_with_star("zh")

      get(decks_path)

      expect(rendered).to have_no_link("★ Starred")
    end

    def portuguese_deck_with_flag(language)
      login_as(default_user)
      create(:reading_deck, language: "pt")
      entry = create(:entry, language:)
      create(:flag, user: default_user, entry:)
    end

    it "links a language's rail to its flagged words once one is flagged" do
      portuguese_deck_with_flag("pt")

      get(decks_path)

      href = section_flags_path("portuguese")
      expect(rendered).to have_link("⚑ Flagged", href:)
    end

    it "links no flagged words before a word in the language is flagged" do
      portuguese_deck_with_flag("zh")

      get(decks_path)

      expect(rendered).to have_no_link("⚑ Flagged")
    end

    it "groups basic decks under Basic" do
      login_as(default_user)
      create(:deck)

      get(decks_path)

      expect(rendered).to have_css("h2", text: "Basic")
    end

    it "groups music decks under Music" do
      login_as(default_user)
      create(:music_deck)

      get(decks_path)

      expect(rendered).to have_css("h2", text: "Music")
    end

    it "shows the deck count in a section heading" do
      login_as(default_user)
      create(:deck)

      get(decks_path)

      expect(rendered).to have_css(".section-meta", text: "1 deck")
    end

    it "shows 'No cards yet' for empty deck" do
      login_as(default_user)
      create(:deck, user: default_user)

      get(decks_path)

      expect(rendered).to have_text("No cards yet")
    end

    it "shows the remaining count for a deck with cards" do
      deck = create(:deck, user: default_user)
      create(:basic_card, deck:)
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_text("1 of 1 left")
    end

    it "shows how much of a language deck's list is known" do
      create(:language_card, correct_streak: 4)
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_css(".rail-heat", text: "100% known")
    end

    it "shows no heat on a deck without a word list" do
      deck = create(:deck)
      create(:basic_card, deck:)
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_no_css(".rail-heat")
    end

    it "labels each deck with its type" do
      login_as(default_user)
      create(:deck, user: default_user)

      get(decks_path)

      expect(rendered).to have_css(".rail-type", text: "Basic")
    end

    it "links the deck name to its study page" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_link(deck.name, href: deck_study_path(deck))
    end

    it "shows Done for a deck whose cards are all done" do
      deck = create(:deck, user: default_user)
      create(:basic_card, :done, deck:)
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_text("All 1 done ✓")
    end

    def studied_deck(name, at)
      create(
        :deck, user: default_user, name:, last_studied_at: at, goal_mode: "none"
      )
    end

    def featured_title(name)
      have_css(".rail-card--featured .rail-title", text: name)
    end

    it "features the most recently studied deck when no goal is unmet" do
      login_as(default_user)
      studied_deck("New", 1.hour.ago)
      studied_deck("Old", 2.days.ago)

      get(decks_path)

      expect(rendered).to featured_title("New")
    end

    it "notes when the featured deck was last studied" do
      login_as(default_user)
      studied_deck("Deck", 1.hour.ago)

      get(decks_path)

      expect(rendered).to have_text("Last studied about 1 hour ago")
    end

    # A deck with a card to study.
    def carded_deck(**)
      deck = create(:deck, user: default_user, **)
      deck.tap { create(:basic_card, deck:) }
    end

    def seed_unmet_and_recent
      studied_deck("Recent", 1.hour.ago)
      carded_deck(name: "Zebra")
      carded_deck(name: "Apple")
    end

    it "features the first deck with an unmet goal over a recent one" do
      login_as(default_user)
      seed_unmet_and_recent

      get(decks_path)

      expect(rendered).to featured_title("Apple")
    end

    def level_deck(name, level)
      deck = create(:reading_deck, word_list: create(:word_list, level:, name:))
      deck.tap { create(:language_card, deck:) }
    end

    it "features the deck the reading map puts next in a language" do
      login_as(default_user)
      [1, 2].each { create(:word_list, curriculum: true, level: it) }
      { "A" => 2, "B" => 1 }.each { |name, level| level_deck(name, level) }

      get(decks_path)

      expect(rendered).to featured_title("B")
    end

    it "labels a featured deck with an unmet goal as up next" do
      login_as(default_user)
      carded_deck

      get(decks_path)

      expect(rendered).to have_css(".featured-label", text: "Up next")
    end

    def seed_met_and_unmet
      met = create(:deck, user: default_user, name: "Apple", study_goal: 1)
      met.study_days.create!(studied_on: Date.current, completed_count: 1)
      carded_deck(name: "Zebra")
    end

    it "skips decks that have met today's goal" do
      login_as(default_user)
      seed_met_and_unmet

      get(decks_path)

      expect(rendered).to featured_title("Zebra")
    end

    def seed_waiting_and_unmet
      waiting = create(:deck, user: default_user, name: "Apple")
      create(:basic_card, :correct_today, deck: waiting)
      carded_deck(name: "Zebra")
    end

    it "skips decks waiting for tomorrow" do
      login_as(default_user)
      seed_waiting_and_unmet

      get(decks_path)

      expect(rendered).to featured_title("Zebra")
    end

    it "keeps the featured deck in its natural position as well" do
      login_as(default_user)
      studied_deck("Deck", 1.hour.ago)

      get(decks_path)

      expect(rendered).to have_css(".rail-card", count: 2)
    end

    it "features nothing when no goal is unmet and nothing was studied" do
      login_as(default_user)
      create(:deck, user: default_user, goal_mode: "none")

      get(decks_path)

      expect(rendered).to have_no_css(".rail-card--featured")
    end

    it "renders the scroll arrows hidden for the controller to reveal" do
      login_as(default_user)
      create(:deck, user: default_user)

      get(decks_path)

      expect(rendered)
        .to have_css(".rail-arrow[hidden]", count: 2, visible: :hidden)
    end

    it "features a deck in each section" do
      login_as(default_user)
      create(:language_card, deck: create(:reading_deck))
      carded_deck

      get(decks_path)

      expect(rendered).to have_css(".rail-card--featured", count: 2)
    end

    # A deck half finished.
    def half_done_deck
      deck = create(:deck, user: default_user)
      create(:basic_card, :done, deck:)
      create(:basic_card, deck:)
      login_as(default_user)
    end

    it "shows a deck's words by level" do
      half_done_deck

      get(decks_path)

      expect(rendered).to have_css(".level-bar__finished")
    end

    it "says how much of a deck is finished" do
      half_done_deck

      get(decks_path)

      expect(rendered).to have_css(".round-tag", text: "50% finished")
    end

    it "marks a deck whose cards are all finished as complete" do
      deck = create(:deck, user: default_user)
      create(:basic_card, :done, deck:)
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_css(".round-tag--complete", text: "Complete ✓")
    end

    it "marks a music deck past its last round as complete" do
      deck = create(:music_deck, user: default_user, round: 4)
      create(:music_card, deck:)
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_css(".round-tag--complete", text: "Complete ✓")
    end

    it "shows a music deck's rounds" do
      deck = create(:music_deck, user: default_user, round: 2)
      create(:music_card, deck:)
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_css(".round-tag", text: "Round 2")
    end

    it "shows a catalog badge for a public deck" do
      create(:deck, user: default_user, visibility: "public")
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_css("[title='In catalog']")
    end

    it "does not show a catalog badge for a private deck" do
      create(:deck, user: default_user, visibility: "private")
      login_as(default_user)

      get(decks_path)

      expect(rendered).to have_no_css("[title='In catalog']")
    end
  end

  describe "#show" do
    it "renders the deck page" do
      deck = create(:deck)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_text(deck.name)
    end

    it "shows empty message when deck has no cards" do
      deck = create(:deck)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_text("no cards yet")
    end

    it "shows card table when deck has cards" do
      deck = create(:deck)
      create(:basic_card, deck:, front: "Test Front", back: "Test Back")
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_text("Test Front")
    end

    it "shows a reading column when a card has a reading" do
      deck = create(:language_card, reading: "nǐ hǎo").deck
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_css("th", text: "Reading")
    end

    it "omits the reading column when no card has a reading" do
      deck = create(:deck)
      create(:basic_card, deck:, reading: nil)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_css("th", text: "Reading")
    end

    it "shows study link when deck has cards" do
      deck = create(:deck)
      create(:basic_card, deck:)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_text("Study Deck")
    end

    it "shows a music deck's round" do
      deck = create(:music_deck, round: 2)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_css(".catalog-show-meta", text: "Round 2")
    end

    it "leaves the round out for other decks" do
      deck = create(:deck, round: 2)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_css(".catalog-show-meta", text: "Round")
    end

    it "shows the language of a language deck" do
      deck = create(:reading_deck, user: default_user)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_css(".catalog-show-meta", text: "Mandarin")
    end

    it "marks a private deck as private" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_css(".catalog-show-meta", text: "Private")
    end

    it "marks a public deck as in the catalog" do
      deck = create(:deck, user: default_user, visibility: "public")
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_css(".catalog-show-meta", text: "In catalog")
    end

    def deck_with_card
      create(:language_card, deck: create(:reading_deck)).deck
    end

    it "offers no create-reverse button" do
      deck = deck_with_card
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_text("Create reverse deck")
    end

    it "prevents viewing another user's deck" do
      other_deck = create(:deck, user: create(:user))
      login_as(default_user)

      get(deck_path(other_deck))

      expect(response).to have_http_status(:not_found)
    end

    it "shows a share button when the deck is not shared" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_button("Share Link")
    end

    it "shows a revoke button when the deck is shared" do
      deck = create(:deck, user: default_user)
      deck.generate_share_token!
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_text("Revoke Link")
    end

    it "hides the share button when the deck is shared" do
      deck = create(:deck, user: default_user).tap(&:generate_share_token!)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_button("Share Link")
    end

    it "shows the share URL when the deck is shared" do
      deck = create(:deck, user: default_user).tap(&:generate_share_token!)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered)
        .to have_field(type: "text", with: shared_deck_url(deck.share_token))
    end

    it "shows Mark Complete while a card is unfinished" do
      deck = create(:deck, user: default_user)
      create(:basic_card, deck:)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_button("Mark Complete")
    end

    it "hides Mark Complete once every card is finished" do
      deck = create(:deck, user: default_user)
      create(:basic_card, :done, deck:)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_button("Mark Complete")
    end

    it "hides Mark Complete on an empty deck" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_button("Mark Complete")
    end

    it "hides Mark Complete on a music deck" do
      deck = create(:music_deck, user: default_user)
      create(:music_card, deck:)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_button("Mark Complete")
    end

    it "shows Reset Progress on a deck with cards" do
      deck = create(:deck, user: default_user)
      create(:basic_card, deck:)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_button("Reset Progress")
    end

    it "hides Reset Progress on an empty deck" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_button("Reset Progress")
    end

    it "shows the Replace cards link for a text deck" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_link("Replace cards")
    end

    it "does not show the Replace cards link for a music deck" do
      deck = create(:music_deck, user: default_user)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_link("Replace cards")
    end

    it "shows 'Add to Catalog' for an admin owner of a private deck" do
      admin = create(:user, :admin)
      deck = create(:deck, user: admin)
      login_as(admin)

      get(deck_path(deck))

      expect(rendered).to have_button("Add to Catalog")
    end

    it "shows 'Remove from Catalog' for an admin owner of a public deck" do
      admin = create(:user, :admin)
      deck = create(:deck, user: admin, visibility: "public")
      login_as(admin)

      get(deck_path(deck))

      expect(rendered).to have_button("Remove from Catalog")
    end

    it "does not show catalog buttons for a non-admin owner" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      get(deck_path(deck))

      expect(rendered).to have_no_button("Add to Catalog")
    end
  end

  describe "#destroy" do
    it "deletes the deck" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      expect { delete(deck_path(deck)) }.to change(Deck, :count).by(-1)
    end

    it "deletes the deck's cards" do
      deck = create(:deck, user: default_user)
      create(:basic_card, deck:)
      login_as(default_user)

      expect { delete(deck_path(deck)) }.to change(Card, :count).by(-1)
    end

    it "redirects to the decks index" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      delete(deck_path(deck))

      expect(response).to redirect_to(decks_path)
    end

    it "sets a success flash" do
      deck = create(:deck, user: default_user)
      login_as(default_user)

      delete(deck_path(deck))

      expect(flash[:success]).to eq("Deck deleted")
    end

    it "prevents deleting another user's deck" do
      other_deck = create(:deck, user: create(:user))
      login_as(default_user)

      delete(deck_path(other_deck))

      expect(response).to have_http_status(:not_found)
    end

    it "does not delete another user's deck" do
      other_deck = create(:deck, user: create(:user))
      login_as(default_user)

      expect { delete(deck_path(other_deck)) }.not_to change(Deck, :count)
    end
  end

  describe "#new" do
    it "renders the new deck form" do
      login_as(default_user)

      get(new_deck_path)

      expect(rendered).to have_text("Create New Deck")
    end
  end

  describe "#create" do
    def deck_params(name:, csv_file:, deck_type: nil)
      attrs = { name:, cards_csv: csv_file }
      attrs[:deck_type] = deck_type if deck_type
      { deck: attrs }
    end

    context "when deck creation succeeds" do
      it "redirects to decks index" do
        csv = fixture_file_upload("decks/basic.csv", "text/csv")
        login_as(default_user)

        post(decks_path, params: deck_params(name: "Test", csv_file: csv))

        expect(response).to redirect_to(decks_path)
      end

      it "sets success flash message" do
        csv = fixture_file_upload("decks/basic.csv", "text/csv")
        login_as(default_user)

        post(decks_path, params: deck_params(name: "Test", csv_file: csv))

        expect(flash[:success]).to eq("Deck created successfully")
      end
    end

    context "when deck creation fails" do
      it "renders new deck form" do
        csv = fixture_file_upload("decks/basic.csv", "text/csv")
        login_as(default_user)

        post(decks_path, params: deck_params(name: "", csv_file: csv))

        expect(rendered).to have_text("Create New Deck")
      end

      it "sets error flash message" do
        csv = fixture_file_upload("decks/basic.csv", "text/csv")
        login_as(default_user)

        post(decks_path, params: deck_params(name: "", csv_file: csv))

        expect(flash.now[:error]).to eq("Name can't be blank")
      end
    end

    # Language decks are no longer creatable; a submission naming that type
    # (a stale form, a hand-rolled POST) falls through to Basic rather than
    # erroring, since a freeform CSV is exactly what a Basic deck is for.
    context "when deck_type is 'language'" do
      def post_language_deck
        csv = fixture_file_upload("decks/basic.csv", "text/csv")
        login_as(default_user)
        post(
          decks_path,
          params: deck_params(
            name: "Vocab", csv_file: csv, deck_type: "language",
          ),
        )
      end

      it "creates a basic deck instead" do
        post_language_deck

        expect(default_user.decks.sole).to be_a(BasicDeck)
      end

      it "creates no word_list" do
        expect { post_language_deck }.not_to change(WordList, :count)
      end
    end

    context "when deck_type is 'music'" do
      def post_music_deck(name: "Music Test")
        csv = fixture_file_upload("decks/music.csv", "text/csv")
        login_as(default_user)
        post(
          decks_path,
          params: deck_params(name:, csv_file: csv, deck_type: "music"),
        )
      end

      it "creates a MusicDeck" do
        expect { post_music_deck }.to change(MusicDeck, :count).by(1)
      end

      it "does not create a BasicDeck" do
        expect { post_music_deck }.not_to change(BasicDeck, :count)
      end

      it "redirects to decks index" do
        post_music_deck

        expect(response).to redirect_to(decks_path)
      end

      it "re-renders the form when validation fails" do
        post_music_deck(name: "")

        expect(rendered).to have_text("Create New Deck")
      end
    end
  end
end
