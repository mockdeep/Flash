# frozen_string_literal: true

RSpec.describe Components::StudyMenu, type: :view do
  def render_menu
    menu =
      described_class.new(label: "Text size", letter: "A", modifier: "size")
    Capybara.string(view.render(menu) { "choices" })
  end

  it "shows what is picked on its button" do
    expect(render_menu).to have_button("Text size", text: "A")
  end

  it "opens its menu from the button" do
    expect(render_menu)
      .to have_css(%(button[data-action="click->disclosure#toggle"]))
  end

  it "labels its menu" do
    expect(render_menu)
      .to have_css(".study-menu__label", text: "Text size", visible: :hidden)
  end

  it "holds the choices in its menu" do
    expect(render_menu)
      .to have_css(".study-menu__panel", text: "choices", visible: :hidden)
  end
end
