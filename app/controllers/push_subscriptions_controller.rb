# frozen_string_literal: true

require_relative "application_controller"

# Saves and removes the current browser's push subscription. Called from the
# notifications toggle on the account page.
class PushSubscriptionsController < ApplicationController
  def create
    attributes = subscription_params.merge(user: current_user)
    subscription =
      PushSubscription.find_or_initialize_by(endpoint: attributes[:endpoint])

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
