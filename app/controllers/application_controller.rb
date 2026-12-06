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

  def log_in(user)
    cleanup_demo_guest(user) unless user.guest?
    session[:user_id] = user.id
    @current_user = user
  end

  def log_out
    session.clear
    @current_user = NullUser.new
  end

  def current_user
    @current_user ||= User.find_by(id: session[:user_id])
  end
  helper_method :current_user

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
