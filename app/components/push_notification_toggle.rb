# frozen_string_literal: true

module Components
  # Turns push notifications on or off for the current browser. The behavior
  # lives in app/javascript/controllers/push_notifications_controller.ts.
  class PushNotificationToggle < Components::Base
    def view_template
      div(class: "field", data:) do
        label do
          input(type: "checkbox", disabled: true, data: checkbox_data)
          plain(" Notifications on this device")
        end

        messages
      end
    end

    private

    def messages
      message(:unsupported) do
        "This browser doesn't support notifications. On iPhone or iPad, " \
          "add this app to your home screen first."
      end

      message(:blocked) do
        "Notifications are blocked for this site. Allow them in your " \
          "browser's site settings to turn them on."
      end
    end

    def data
      {
        controller: "push-notifications",
        push_notifications_public_key_value:
          Rails.configuration.x.web_push.public_key,
        push_notifications_url_value: push_subscription_path,
        push_notifications_sync_url_value: sync_push_subscription_path,
      }
    end

    def checkbox_data
      {
        push_notifications_target: "checkbox",
        action: "change->push-notifications#toggle",
      }
    end

    def message(target, &)
      p(hidden: true, data: { push_notifications_target: target }, &)
    end
  end
end
