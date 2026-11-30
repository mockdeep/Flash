# frozen_string_literal: true

RSpec.describe Components::CardMenu, type: :view do
  def render_menu(deck: create(:deck))
    Capybara.string(view.render(described_class.new(deck:)))
  end

  def mandarin_menu = render_menu(deck: create(:reading_deck))

  it "renders the toggle wired to the disclosure controller" do
    expect(render_menu)
      .to have_css(%(button[data-action="click->disclosure#toggle"]))
  end

  it "renders a size option for each size" do
    page = render_menu

    described_class::SIZES.each_key do |code|
      expect(page).to have_css(%([data-size="#{code}"]), visible: :hidden)
    end
  end

  it "closes the menu when a size option is picked" do
    expect(render_menu).to have_css(
      %([data-size][data-action~="click->disclosure#close"]),
      visible: :hidden,
    )
  end

  it "omits the font section outside Mandarin" do
    expect(render_menu).to have_no_css("[data-font]", visible: :hidden)
  end

  it "omits the characters section outside Mandarin" do
    expect(render_menu).to have_no_text(:all, "Characters")
  end

  it "shows the characters section on a Mandarin deck" do
    expect(mandarin_menu).to have_text("Characters")
  end

  it "renders a font option for each font on a Mandarin deck" do
    page = mandarin_menu

    described_class::FONTS.each_key do |code|
      expect(page).to have_css(%([data-font="#{code}"]), visible: :hidden)
    end
  end

  it "labels the font section" do
    expect(mandarin_menu).to have_text("Font")
  end

  it "previews font options with a hanzi letter" do
    expect(mandarin_menu).to have_text("汉")
  end

  it "wires font options to the font controller and menu close" do
    expect(mandarin_menu).to have_css(
      %([data-font][data-action="click->font#setFont click->disclosure#close"]),
      visible: :hidden,
    )
  end
end
