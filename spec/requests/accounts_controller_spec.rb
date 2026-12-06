# frozen_string_literal: true

RSpec.describe AccountsController do
  def valid_create_params
    {
      user: {
        username: "demo_user",
        email: "demo@exampoo.com",
        password: "super-secure",
        password_confirmation: "super-secure",
        time_zone: "UTC",
      },
    }
  end

  def invalid_create_params
    {
      user: {
        email: "demo#exampoo.com",
        password: "super-secure",
        password_confirmation: "not-super-insecure",
      },
    }
  end

  describe "#new" do
    it "renders a new form" do
      get(new_account_path)

      expect(response.body).to include("Create Your Account")
    end
  end

  describe "#create" do
    context "when the user successfully saves" do
      it "flashes a success message" do
        post(account_path, params: valid_create_params)

        expect(flash[:success]).to include("Account created")
      end

      it "sets the user_id in the session" do
        post(account_path, params: valid_create_params)

        expect(session[:user_id]).to eq(User.last.id)
      end

      it "redirects to the root path" do
        post(account_path, params: valid_create_params)

        expect(response).to redirect_to(root_path)
      end

      it "stores the submitted time zone" do
        params = valid_create_params
        params[:user][:time_zone] = "America/New_York"

        post(account_path, params:)

        expect(User.last.time_zone).to eq("America/New_York")
      end
    end

    context "when a guest signs up" do
      def try_a_deck
        deck = create(:deck, visibility: "public")
        create(:basic_card, deck:)
        post(try_catalog_path(deck), params: { time_zone: "UTC" })
        User.last
      end

      it "makes no new user" do
        try_a_deck

        expect { post(account_path, params: valid_create_params) }
          .not_to change(User, :count)
      end

      it "makes the guest a user" do
        guest = try_a_deck

        post(account_path, params: valid_create_params)

        expect(guest.reload.role).to eq("user")
      end

      it "gives the guest the account's details" do
        guest = try_a_deck

        post(account_path, params: valid_create_params)

        expect(guest.reload.email).to eq("demo@exampoo.com")
      end

      it "keeps the guest's decks" do
        guest = try_a_deck
        deck = guest.decks.sole

        post(account_path, params: valid_create_params)

        expect(guest.reload.decks).to eq([deck])
      end

      it "logs in as the account" do
        guest = try_a_deck

        post(account_path, params: valid_create_params)

        expect(session[:user_id]).to eq(guest.id)
      end

      it "ends demo mode" do
        try_a_deck

        post(account_path, params: valid_create_params)

        expect(session[:demo]).to be_nil
      end

      it "leaves the guest a guest when the account doesn't save" do
        guest = try_a_deck

        post(account_path, params: invalid_create_params)

        expect(guest.reload.role).to eq("guest")
      end

      it "keeps demo mode when the account doesn't save" do
        try_a_deck

        post(account_path, params: invalid_create_params)

        expect(session[:demo]).to be(true)
      end
    end

    context "when the user does not successfully save" do
      it "flashes an error message" do
        post(account_path, params: invalid_create_params)

        expect(response.body).to include("There was a problem")
      end

      it "renders the new page" do
        post(account_path, params: invalid_create_params)

        expect(response.body).to include("Create Your Account")
      end
    end
  end

  describe "#show" do
    it "redirects to log in page when user is not logged in" do
      get(account_path)

      expect(response).to redirect_to(new_session_path)
    end

    it "renders the user account page" do
      login_as(default_user)

      get(account_path)

      expect(response.body).to include("My Account")
    end

    it "shows a supporter badge for subscribers" do
      create(:subscription, user: default_user)
      login_as(default_user)

      get(account_path)

      expect(rendered).to have_css(".supporter-badge")
    end

    it "does not show a supporter badge for non-subscribers" do
      login_as(default_user)

      get(account_path)

      expect(rendered).to have_no_css(".supporter-badge")
    end
  end

  describe "#update" do
    def valid_update_params = { user: { email: "new@email.com" } }
    def invalid_update_params = { user: { email: "new#email.com" } }

    context "when the user is not logged in" do
      it "redirects to log in page" do
        put(account_path, params: valid_update_params)

        expect(response).to redirect_to(new_session_path)
      end

      it "does not update the user" do
        user = create(:user, email: "demo@exampoo.com")

        expect { put(account_path, params: valid_update_params) }
          .to not_change_record(user, :email).from("demo@exampoo.com")
      end
    end

    context "when the user successfully updates" do
      it "updates the user" do
        login_as(default_user)

        expect { put(account_path, params: valid_update_params) }
          .to change_record(default_user, :email)
          .to("new@email.com")
      end

      it "flashes a success message" do
        login_as(default_user)

        put(account_path, params: valid_update_params)

        expect(flash[:success]).to include("updated successfully")
      end

      it "redirects to the root path" do
        login_as(default_user)

        put(account_path, params: valid_update_params)

        expect(response).to redirect_to(root_path)
      end
    end

    it "updates the milestone goal" do
      login_as(default_user)

      expect { put(account_path, params: { user: { study_goal: 25 } }) }
        .to change_record(default_user, :study_goal).to(25)
    end

    it "updates the time zone" do
      login_as(default_user)
      params = { user: { time_zone: "America/New_York" } }

      expect { put(account_path, params:) }
        .to change_record(default_user, :time_zone).to("America/New_York")
    end

    context "when the user does not successfully update" do
      it "does not update the user" do
        login_as(default_user)

        expect { put(account_path, params: invalid_update_params) }
          .not_to change_record(default_user, :email)
      end

      it "flashes an error message" do
        login_as(default_user)

        put(account_path, params: invalid_update_params)

        expect(flash.now[:error]).to include("problem updating your account")
      end

      it "renders the show template" do
        login_as(default_user)

        put(account_path, params: invalid_update_params)

        expect(response.body).to include("My Account")
      end
    end
  end

  describe "#remove" do
    it "redirects to log in page when user is not logged in" do
      get(remove_account_path)

      expect(response).to redirect_to(new_session_path)
    end

    it "renders a confirmation page with the username" do
      login_as(default_user)

      get(remove_account_path)

      expect(response.body).to include("Delete Account", default_user.username)
    end
  end

  describe "#destroy" do
    context "when user is not logged in" do
      it "redirects to log in page" do
        delete(account_path)

        expect(response).to redirect_to(new_session_path)
      end

      it "does not destroy the user" do
        user = create(:user)

        expect { delete(account_path) }.to not_delete_record(user)
      end
    end

    context "when the user is successfully destroyed" do
      it "clears the session" do
        login_as(default_user)

        delete(account_path)

        expect(session[:user_id]).to be_nil
      end

      it "flashes a success message" do
        login_as(default_user)

        delete(account_path)

        expect(flash[:success]).to include("Account permanently deleted")
      end

      it "redirects to the root path" do
        login_as(default_user)

        delete(account_path)

        expect(response).to redirect_to(root_path)
      end
    end
  end
end
