# frozen_string_literal: true

RSpec.describe MilestonesController do
  def update_milestone(deck, **params)
    patch(deck_milestone_path(deck), params:)
  end

  # Two cards a step from finished, so a target for today has a goal of 2.
  # Two cards a step from finished, never seen: at the assumed hit rate, 11
  # cards to study.
  def target_deck(*traits)
    deck = create(:deck, *traits)
    create_list(:basic_card, 2, deck:, correct_streak: Deck::LEVELS - 1)
    deck
  end

  # A demo guest's copy of a public deck, the guest logged in.
  def guest_deck
    public_deck = create(:deck, visibility: "public")
    create(:basic_card, deck: public_deck)
    post(try_catalog_path(public_deck), params: { time_zone: "UTC" })
    Deck.last
  end

  def target_params
    { deck: { goal_mode: "target", target_date: Date.current } }
  end

  def chapter_params(snippet)
    target_date = 30.days.from_now.to_date
    { goal_mode: "target", target_date:, target_snippet_id: snippet.id }
  end

  describe "#update" do
    it "sets a chapter to get up to" do
      login_as(default_user)
      deck, (snippet,) = chapter_deck(0, 0)

      expect { update_milestone(deck, deck: chapter_params(snippet)) }
        .to change_record(deck, :target_snippet_id).to(snippet.id)
    end

    it "updates the deck study goal" do
      login_as(default_user)
      deck = create(:deck)

      expect { update_milestone(deck, deck: { study_goal: 25 }) }
        .to change_record(deck, :study_goal).to(25)
    end

    it "updates a guest's study goal" do
      deck = guest_deck

      expect { update_milestone(deck, deck: { study_goal: 25 }) }
        .to change_record(deck, :study_goal).to(25)
    end

    it "redirects to the study page" do
      login_as(default_user)
      deck = create(:deck)

      update_milestone(deck, deck: { study_goal: 25 })

      expect(response).to redirect_to(deck_study_path(deck))
    end

    it "sets the deck's target" do
      login_as(default_user)
      deck = target_deck

      expect { update_milestone(deck, **target_params) }
        .to change_record(deck, :target_date).to(Date.current)
    end

    it "leaves a target that can't be reached unset" do
      login_as(default_user)
      deck = create(:basic_card).deck

      expect { update_milestone(deck, **target_params) }
        .not_to change_record(deck, :goal_mode)
    end

    it "says why a target can't be reached" do
      login_as(default_user)
      deck = create(:basic_card).deck

      update_milestone(deck, **target_params)

      expect(flash[:error]).to start_with("Target date can't be before")
    end

    it "saves today's goal from a new target" do
      login_as(default_user)
      deck = target_deck

      update_milestone(deck, **target_params)

      expect(deck.study_days.sole.goal).to eq(11)
    end

    it "starts a new batch when the target changes" do
      login_as(default_user)
      deck = target_deck
      deck.study_days.create!(studied_on: Date.current, completed_count: 3)

      update_milestone(deck, **target_params)

      expect(deck.study_days.sole.completed_count).to eq(0)
    end

    it "clears today's goal when switching to a daily goal" do
      login_as(default_user)
      deck = create(:deck, :with_target)
      deck.study_days.create!(studied_on: Date.current, goal: 5)

      update_milestone(deck, deck: { goal_mode: "session" })

      expect(deck.study_days.sole.goal).to be_nil
    end

    it "switches the deck to no goal" do
      login_as(default_user)
      deck = create(:deck)

      expect { update_milestone(deck, deck: { goal_mode: "none" }) }
        .to change_record(deck, :goal_mode).to("none")
    end

    it "recalculates on request" do
      login_as(default_user)
      deck = target_deck(:with_target)
      deck.study_days.create!(studied_on: Date.current, goal: 5)

      update_milestone(deck, **target_params, recalculate: "Recalculate")

      expect(deck.study_days.sole.goal).to eq(11)
    end

    it "leaves the batch alone when the target is unchanged" do
      login_as(default_user)
      deck = create(:deck)
      deck.study_days.create!(studied_on: Date.current, completed_count: 3)

      update_milestone(deck, deck: { study_goal: 25 })

      expect(deck.study_days.sole.completed_count).to eq(3)
    end

    it "prevents updating another user's deck" do
      login_as(default_user)
      other_deck = create(:deck, user: create(:user))

      update_milestone(other_deck, deck: { study_goal: 25 })

      expect(response).to have_http_status(:not_found)
    end

    it "redirects to sign in when not authenticated" do
      deck = create(:deck)

      update_milestone(deck, deck: { study_goal: 25 })

      expect(response).to redirect_to(new_session_path)
    end
  end
end
