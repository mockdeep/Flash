# frozen_string_literal: true

RSpec.describe Components::StudySettings, type: :view do
  def render_menu(deck: create(:deck))
    Capybara.string(view.render(described_class.new(deck:)))
  end

  def mandarin_menu = render_menu(deck: create(:reading_deck))

  it "offers a text size menu" do
    expect(render_menu).to have_button("Text size")
  end

  it "offers a font menu on a Mandarin deck" do
    expect(mandarin_menu).to have_button("Font")
  end

  it "shows a traditional deck's script on its characters menu" do
    page = render_menu(deck: create(:reading_deck, script: "traditional"))

    expect(page).to have_button("Characters", text: "繁")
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

  it "omits the font menu outside Mandarin" do
    expect(render_menu).to have_no_css("[data-font]", visible: :hidden)
  end

  it "omits the characters menu outside Mandarin" do
    expect(render_menu).to have_no_button("Characters")
  end

  it "offers a characters menu on a Mandarin deck" do
    expect(mandarin_menu).to have_button("Characters", text: "简")
  end

  it "renders a font option for each font on a Mandarin deck" do
    page = mandarin_menu

    described_class::FONTS.each_key do |code|
      expect(page).to have_css(%([data-font="#{code}"]), visible: :hidden)
    end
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
