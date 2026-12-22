# frozen_string_literal: true

RSpec.describe ChapterHeading do
  def heading(title, kanji: true, numbers: [2], numeral: "II")
    described_class.call(
      numeral:,
      numbers:,
      title:,
      translation: "Rich",
      kanji:,
    )
  end

  it "heads a chapter with no numeral by its title alone" do
    expect(heading("Prólogo", numeral: "prologo"))
      .to eq(heading: "Prólogo", heading_translation: "Rich")
  end

  it "numbers a chapter's part by its Roman numeral" do
    expect(heading("Escudero", kanji: false, numeral: "III.2")[:heading])
      .to eq("III.2 — Escudero")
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

  it "numbers a chapter's part in kanji" do
    expect(heading("切符", numbers: [9, 2])[:heading]).to eq("九の二　切符")
  end

  it "numbers a part's translation in digits" do
    expect(heading("切符", numbers: [9, 2])[:heading_translation])
      .to eq("9.2 — Rich")
  end

  it "writes ten as a lone ten" do
    expect(heading("十", numbers: [10])[:heading]).to eq("十")
  end

  it "writes twenty-one with its tens and ones" do
    expect(heading("二十一", numbers: [21])[:heading]).to eq("二十一")
  end
end
