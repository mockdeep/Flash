# frozen_string_literal: true

RSpec.describe Components::CardFront, type: :view do
  def render_front(card)
    component = described_class.new(text: "生", deck: card.deck, card:)
    Capybara.string(view.render(component))
  end

  it "shows the word the card's kanji is read in" do
    card = create(:language_card, front: "生", example_word: "先生")

    expect(render_front(card))
      .to have_css(".card-front__example-word[lang='ja']", text: "先生")
  end

  it "leaves the word out when the card has none" do
    card = create(:language_card, front: "生")

    expect(render_front(card)).to have_no_css(".card-front__example-word")
  end
end
