# frozen_string_literal: true

RSpec.describe "user sessions" do
  def create_user
    create(:user, password: "secret", password_confirmation: "secret")
  end

  def sign_in_with(email:, password: "secret")
    visit("/")

    click_on("Log In")

    expect(page).to have_text("Welcome Back")

    fill_in("Email", with: email)
    fill_in("Password", with: password)

    click_on("Log In")
  end

  def log_out(user)
    click_on(user.username)
    click_on("Log Out")
  end

  it "allows a user to log into their account" do
    user = create_user
    sign_in_with(email: user.email)

    expect(page).to have_button(user.username)
    expect(page).to have_no_link("Log In")
  end

  it "allows a user to log out" do
    user = create_user
    sign_in_with(email: user.email)

    log_out(user)

    expect(page).to have_link("Log In")
    expect(page).to have_no_text(user.username)
  end

  def sign_in_both(first, second)
    sign_in_with(email: first.email)
    click_on(first.username)
    click_on("Add Account")
    fill_in("Email", with: second.email)
    fill_in("Password", with: "secret")
    click_on("Log In")
  end

  def switch_to(current, other)
    click_on(current.username)
    click_on(other.username)
  end

  it "switches between accounts signed in on the device" do
    parent = create_user
    kid = create_user
    sign_in_both(parent, kid)

    switch_to(kid, parent)

    expect(page).to have_css(".nav-user", text: parent.username)
  end
end
