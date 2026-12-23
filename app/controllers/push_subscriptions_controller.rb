# frozen_string_literal: true

require_relative "application_controller"

# Saves and removes the current user's push subscription for this browser, and
# keeps track of who's logged in on it so only they get notifications.
class PushSubscriptionsController < ApplicationController
  skip_before_action(:authenticate_user, only: :sync)

  def create
    attributes = subscription_params.merge(active: true)
    subscription = current_user.push_subscriptions
      .find_or_initialize_by(endpoint: attributes[:endpoint])

    if subscription.update(attributes)
      head(:created)
    else
      head(:unprocessable_content)
    end
  end

  def destroy
    endpoint = params.expect(:endpoint)
    current_user.push_subscriptions.destroy_by(endpoint:)
    head(:no_content)
  end

  # Called on page load after someone logs in or out, and by the
  # notifications toggle. Responds with whether the current user gets
  # notifications on this browser.
  def sync
    endpoint = params.expect(:endpoint)
    user_ids = current_user.logged_in? ? [current_user.id] : []
    active = PushSubscription.sync(endpoint:, user_ids:)

    render(json: { active: active.exists? })
  end

  private

  # Takes the shape of the browser's `PushSubscription.toJSON()`.
  def subscription_params
    subscription =
      params.expect(subscription: [:endpoint, { keys: [:p256dh, :auth] }])

    {
      endpoint: subscription[:endpoint],
      p256dh_key: subscription.dig(:keys, :p256dh),
      auth_key: subscription.dig(:keys, :auth),
    }
  end
end
