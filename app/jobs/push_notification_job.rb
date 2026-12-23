# frozen_string_literal: true

require_relative "application_job"

class PushNotificationJob < ApplicationJob
  # The user may have turned notifications off before the job ran.
  discard_on(ActiveJob::DeserializationError)

  retry_on(
    WebPush::TooManyRequests,
    WebPush::PushServiceError,
    wait: :polynomially_longer,
  )

  def perform(subscription, title:, body:, path:)
    # The user may have logged out of the browser before the job ran.
    return unless subscription.active?

    subscription.deliver(title:, body:, path:)
  end
end
