# frozen_string_literal: true

RSpec.describe AccountSwitchesController do
  describe "#create" do
    it "switches to another account signed in on the device" do
      other = create(:user)
      login_as(other)
      login_as(default_user)

      post(account_switch_path, params: { user_id: other.id })

      expect(session[:user_id]).to eq(other.id)
    end

    it "redirects to the home page" do
      other = create(:user)
      login_as(other)
      login_as(default_user)

      post(account_switch_path, params: { user_id: other.id })

      expect(response).to redirect_to(root_path)
    end

    it "keeps both accounts signed in" do
      other = create(:user)
      login_as(other)
      login_as(default_user)

      post(account_switch_path, params: { user_id: other.id })

      expect(session[:user_ids]).to contain_exactly(other.id, default_user.id)
    end

    it "refuses an account not signed in on the device" do
      other = create(:user)
      login_as(default_user)

      post(account_switch_path, params: { user_id: other.id })

      expect(response).to have_http_status(:not_found)
    end

    it "redirects to log in when no one is logged in" do
      post(account_switch_path, params: { user_id: default_user.id })

      expect(response).to redirect_to(new_session_path)
    end
  end
end
