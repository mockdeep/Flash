# frozen_string_literal: true

RSpec.describe ChapterHeading do
  def heading(title, kanji: true, position: 2, translation: "Rich")
    described_class.call(numeral: "II", position:, title:, translation:, kanji:)
  end

  it "numbers a chapter by its Roman numeral" do
    expect(heading("Torrente", kanji: false))
      .to eq(heading: "II — Torrente", heading_translation: "II — Rich")
  end

  it "numbers a chapter in kanji" do
    expect(heading("金持ち")[:heading]).to eq("二　金持ち")
  end

  it "numbers its translation in digits" do
    expect(heading("金持ち")[:heading_translation]).to eq("2 — Rich")
  end

  it "heads a chapter whose title is its number by the number alone" do
    expect(heading("二")).to eq(heading: "二", heading_translation: "2")
  end

  it "writes ten as a lone ten" do
    expect(heading("十", position: 10)[:heading]).to eq("十")
  end

  it "writes twenty-one with its tens and ones" do
    expect(heading("二十一", position: 21)[:heading]).to eq("二十一")
  end
end
