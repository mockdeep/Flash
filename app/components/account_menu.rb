# frozen_string_literal: true

module Components
  # The header's username, opening a menu: the account's pages, switching
  # to another account signed in on this device, signing another one in,
  # and logging out.
  class AccountMenu < Components::Base
    attr_accessor :user, :others

    def initialize(user:, others:)
      super()
      self.user = user
      self.others = others
    end

    def view_template
      render_username
      render_menu
    end

    private

    def render_username
      button(class: "nav-user", popovertarget: "account-menu") do
        plain(user.username)
        supporter_badge if user.supporter?
        span(class: "nav-user__caret", aria: { hidden: true }) { "▾" }
      end
    end

    def render_menu
      div(id: "account-menu", popover: true, class: "account-menu") do
        link_to("Account", account_path, class: look)
        link_to("Subscription", subscription_path, class: look)
        render_switches if others.any?
        link_to("Add Account", new_session_path, class: look)
        render_log_outs
      end
    end

    def render_switches
      p(class: "account-menu__label") { "Switch to" }
      others.each do |other|
        button_to(
          other.username,
          account_switch_path,
          params: { user_id: other.id },
          class: look,
        )
      end
    end

    def render_log_outs
      button_to("Log Out", session_path, method: :delete, class: look)
      return if others.none?

      button_to(
        "Log Out All",
        session_path,
        method: :delete,
        params: { everyone: true },
        class: look,
      )
    end

    def look = button_class(:compact, :ghost)
  end
end
