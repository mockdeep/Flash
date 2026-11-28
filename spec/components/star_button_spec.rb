# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::StarButton, type: :view do
  def render_star(place)
    star = described_class.new(language: "zh", headword: "花", star: nil, place:)
    Capybara.string(view.render(star))
  end

  describe ".targets" do
    it "selects a place's stars for the headword" do
      expect(described_class.targets(:lookup, "花"))
        .to eq('.reading-snippet__star[data-star-headword="花"]')
    end

    it "escapes quotes and backslashes in the headword" do
      expect(described_class.targets(:card, %(a"b\\c)))
        .to eq('.card-star[data-star-headword="a\\"b\\\\c"]')
    end
  end

  it "gives the card's star the s key" do
    expect(render_star(:card)).to have_css("button[data-hotkey='s']")
  end

  it "has Turbo apply its stream outside a frame" do
    expect(render_star(:page)).to have_css("form[data-turbo='true']")
  end

  it "gives a popover's star no key" do
    expect(render_star(:lookup)).to have_no_css("[data-hotkey]")
  end
end
