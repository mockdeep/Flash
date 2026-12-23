# frozen_string_literal: true

# One user's notifications on one browser. Users who share a browser share its
# endpoint, so there's a row for each of them. Only the account in use there is
# active: a row goes inactive when its user logs out or switches to another
# account, and active again when they come back.
class PushSubscription < ApplicationRecord
  belongs_to(:user, optional: false)

  scope :active, -> { where(active: true) }

  validates :endpoint, presence: true, uniqueness: { scope: :user_id }
  validates :p256dh_key, :auth_key, presence: true

  def self.enabled?
    Rails.configuration.x.service_worker &&
      Rails.configuration.x.web_push.public_key.present?
  end

  # Turns on the rows for `user_ids` on this browser, and turns off the rest.
  # Returns the rows that are now on.
  def self.sync(endpoint:, user_ids:)
    where(endpoint:).find_each do |subscription|
      subscription.update!(active: user_ids.include?(subscription.user_id))
    end

    where(endpoint:, user_id: user_ids)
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
    # The browser's subscription is gone, so it's gone for every user on it.
    PushSubscription.where(endpoint:).delete_all
  end
end
