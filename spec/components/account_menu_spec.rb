# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::AccountMenu, type: :view do
  def render_menu(others)
    user = build(:user, username: "parent")
    Capybara.string(view.render(described_class.new(user:, others:)))
  end

  it "shows the current account's username" do
    expect(render_menu([])).to have_button("parent")
  end

  it "offers to switch to each other account" do
    other = build_stubbed(:user, username: "kid")

    expect(render_menu([other])).to have_button("kid")
  end

  it "links to the account page" do
    expect(render_menu([])).to have_link("Account", exact: true)
  end

  it "links to the subscription page" do
    expect(render_menu([])).to have_link("Subscription")
  end

  it "offers to log out" do
    expect(render_menu([])).to have_button("Log Out", exact: true)
  end

  it "always offers to add an account" do
    expect(render_menu([])).to have_link("Add Account")
  end

  it "offers to log every account out when there are others" do
    other = build_stubbed(:user, username: "kid")

    expect(render_menu([other])).to have_button("Log Out All")
  end

  it "leaves out Log Out All with one account" do
    expect(render_menu([])).to have_no_button("Log Out All")
  end
end
