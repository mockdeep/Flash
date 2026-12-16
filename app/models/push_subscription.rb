# frozen_string_literal: true

# One browser on one device that a user turned push notifications on for.
class PushSubscription < ApplicationRecord
  belongs_to(:user, optional: false)

  validates :endpoint, presence: true, uniqueness: true
  validates :p256dh_key, :auth_key, presence: true

  def self.enabled?
    Rails.configuration.x.service_worker &&
      Rails.configuration.x.web_push.public_key.present?
  end

  def deliver(title:, body:, path:)
    WebPush.payload_send(
      message: JSON.generate({ title:, body:, path: }),
      endpoint:,
      p256dh: p256dh_key,
      auth: auth_key,
      vapid: Rails.configuration.x.web_push.to_h,
    )
  rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription
    destroy!
  end
end
