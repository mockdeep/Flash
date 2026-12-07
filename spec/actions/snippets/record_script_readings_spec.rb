# frozen_string_literal: true

require "rails_helper"

RSpec.describe Snippets::RecordScriptReadings do
  def snippet_in(language, *tokens)
    snippet = create(:snippet, word_list: create(:word_list, language:))
    create(:snippet_sentence, snippet:, tokens:)
    snippet
  end

  def eaten(language: "ja", script_reading: nil)
    entry = create(:entry, language:, headword: "食べた", reading: "tabeta")
    entry.update!(script_reading:)
    create(:sense, entry:)
  end

  def token(sense, reading = "たべた")
    { "text" => "食べた", "sense_id" => sense.id, "script_reading" => reading }
  end

  it "gives a word's entry the reading the segmenter found" do
    sense = eaten
    described_class.call(snippet_in("ja", token(sense)))

    expect(sense.entry.reload.script_reading).to eq("たべた")
  end

  it "keeps an entry's reading" do
    sense = eaten(script_reading: "たべた")
    described_class.call(snippet_in("ja", token(sense, "くった")))

    expect(sense.entry.reload.script_reading).to eq("たべた")
  end

  it "leaves out a token without a sense" do
    snippet = snippet_in("ja", { "text" => "。", "script_reading" => "。" })

    expect { described_class.call(snippet) }.not_to raise_error
  end

  it "leaves out a word written in kana, which has no reading" do
    sense = eaten
    snippet = snippet_in("ja", { "text" => "食べた", "sense_id" => sense.id })
    described_class.call(snippet)

    expect(sense.entry.reload.script_reading).to be_nil
  end

  it "records nothing in a language without script readings" do
    sense = eaten(language: "zh")
    described_class.call(snippet_in("zh", token(sense)))

    expect(sense.entry.reload.script_reading).to be_nil
  end
end
