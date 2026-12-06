# frozen_string_literal: true

# Switches to another account signed in on this device.
class AccountSwitchesController < ApplicationController
  def create
    log_in(other_accounts.find(params.expect(:user_id)))
    redirect_to(root_path)
  end
end
