# frozen_string_literal: true

RSpec.describe Components::ReadingWord, type: :view do
  def japanese_sense(text, script_reading, reading)
    entry = create(:entry, language: "ja", headword: text, reading:)
    entry.update!(script_reading:)
    create(:sense, entry:)
  end

  def render_word(text, script_reading: nil, reading: "tabeta")
    sense = japanese_sense(text, script_reading, reading)
    lookup = Components::ReadingLookup.new(
      id: "lookup-1", text:, sense:, skip: nil, state: "new",
    )
    piece = Snippet::Piece.new(token: {}, sentence_id: 1, index: 0)
    language = Language::JAPANESE
    view.render(described_class.new(text:, lookup:, piece:, language:))
  end

  it "puts a Japanese word's kana over its kanji" do
    html = render_word("食べた", script_reading: "たべた")

    expect(html).to include("<ruby>食<rt>た</rt>べた<rt></rt></ruby>")
  end

  it "shows no romanized reading over a Japanese word" do
    expect(render_word("食べた")).not_to include("tabeta")
  end
end
