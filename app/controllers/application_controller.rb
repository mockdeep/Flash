# frozen_string_literal: true

require "action_controller"

class ApplicationController < ActionController::Base
  layout false

  around_action(:use_time_zone)
  before_action(:authenticate_user)

  private

  def use_time_zone(&)
    Time.use_zone(current_user.time_zone, &)
  end

  # Remembers the account already signed in too, for sessions from before
  # the switcher, so adding an account keeps it on the menu.
  def log_in(user)
    cleanup_demo_guest(user) unless user.guest?
    remember(current_user)
    remember(user)
    session[:user_id] = user.id
    @current_user = user
  end

  # Leaves the device's other accounts signed in, switching to one of them.
  def log_out
    others = other_accounts.to_a
    log_out_everyone
    others.each { |user| remember(user) }
    log_in(others.first) if others.any?
  end

  def log_out_everyone
    session.clear
    @current_user = NullUser.new
  end

  # Guests stay off the account menu.
  def remember(user)
    return unless user.member?

    session[:user_ids] = [*session[:user_ids], user.id].uniq
  end

  def current_user
    @current_user ||= User.find_by(id: session[:user_id])
  end
  helper_method :current_user

  def other_accounts
    User
      .where(id: session[:user_ids])
      .where.not(id: current_user.id)
      .order(:username)
  end
  helper_method :other_accounts

  def authenticate_user
    return if current_user.logged_in? && !current_user.guest?

    redirect_to(new_session_path)
  end

  def require_admin
    head(:not_found) unless current_user.admin?
  end

  def authenticate_guest
    redirect_to(new_session_path) unless current_user.logged_in?
  end

  # A guest who signed up is the user logging in, so stays.
  def cleanup_demo_guest(user)
    guest_id = session.delete(:demo_user_id)
    session.delete(:demo)
    return if guest_id == user.id

    User.find_by(id: guest_id).destroy!
  end
end
