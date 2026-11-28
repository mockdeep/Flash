# frozen_string_literal: true

require "rails_helper"

RSpec.describe StarsController do
  def star_params(headword = "花")
    { star: { language: "zh", headword: } }
  end

  # A stream's content sits in a <template>, which Capybara doesn't search.
  def button
    template = Nokogiri::HTML5.fragment(response.body).at_css("template")
    Capybara.string(template.inner_html)
  end

  describe "#create" do
    it "stars the word for the user" do
      login_as(default_user)

      post(stars_path, params: star_params, as: :turbo_stream)

      expect(default_user.stars.sole.headword).to eq("花")
    end

    it "keeps one star when the word is starred twice" do
      login_as(default_user)
      create(:star, user: default_user, headword: "花")

      expect { post(stars_path, params: star_params, as: :turbo_stream) }
        .not_to change(Star, :count)
    end

    it "swaps in a button that unstars the word" do
      login_as(default_user)

      post(stars_path, params: star_params, as: :turbo_stream)

      expect(button).to have_button("Unstar 花")
    end

    it "refuses a language that isn't one" do
      login_as(default_user)
      params = { star: { language: "nope", headword: "花" } }

      post(stars_path, params:, as: :turbo_stream)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  it "swaps the star on the answered card" do
    login_as(default_user)

    post(stars_path, params: star_params, as: :turbo_stream)

    target = '.card-star[data-star-headword="花"]'
    expect(response.body).to include(%(targets="#{CGI.escapeHTML(target)}"))
  end

  it "swaps every star in the Read tab's popovers" do
    login_as(default_user)

    post(stars_path, params: star_params, as: :turbo_stream)

    target = '.reading-snippet__star[data-star-headword="花"]'
    expect(response.body).to include(%(targets="#{CGI.escapeHTML(target)}"))
  end

  describe "#destroy" do
    it "unstars the word" do
      login_as(default_user)
      star = create(:star, user: default_user)

      expect { delete(star_path(star), as: :turbo_stream) }
        .to delete_record(star)
    end

    it "swaps in a button that stars the word again" do
      login_as(default_user)
      star = create(:star, user: default_user, headword: "花")

      delete(star_path(star), as: :turbo_stream)

      expect(button).to have_button("Star 花")
    end

    it "is not found for another user's star" do
      login_as(default_user)
      star = create(:star)

      delete(star_path(star), as: :turbo_stream)

      expect(response).to have_http_status(:not_found)
    end
  end
end
