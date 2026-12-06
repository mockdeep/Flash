# frozen_string_literal: true

require "rails_helper"

RSpec.describe Flags::Fetch do
  # Production is the test database itself.
  def connect
    ->(&block) { block.call(ActiveRecord::Base.connection.raw_connection) }
  end

  def fetch(dir = Pathname(Dir.mktmpdir))
    described_class.call(dir, connect:)
    dir
  end

  def words(dir, language = "zh")
    JSON.parse(dir.join("#{language}.json").read)["words"]
  end

  def flower_flag(**)
    entry = create(:entry, headword: "花", reading: "huā")
    create(:flag, entry:, note: "Means to spend here", **)
  end

  it "writes a language's open flags to its file" do
    flower_flag

    expect(words(fetch).sole["term"]).to eq("花")
  end

  it "keeps each flag's note" do
    flower_flag

    expect(words(fetch).sole["flags"].sole["note"]).to eq("Means to spend here")
  end

  it "puts a word's flags together" do
    flag = flower_flag
    create(:flag, entry: flag.entry)

    expect(words(fetch).sole["flags"].size).to eq(2)
  end

  it "keeps the answers a card showed" do
    flower_flag(answers: { correct: "flower" })

    flag = words(fetch).sole["flags"].sole
    expect(flag["answers"]).to eq("correct" => "flower")
  end

  it "gives a Read-tab flag its sentence" do
    sense = create(:sense)
    tokens = [{ "text" => "花", "sense_id" => sense.id }]
    sentence = create(:snippet_sentence, tokens:, body: "花。")
    Flag.for_token(user: create(:user), sentence:, index: 0, note: "Off").save!

    expect(words(fetch).sole["flags"].sole["sentence"]).to eq("花。")
  end

  it "leaves out resolved flags" do
    flower_flag(resolved_at: Time.current)

    expect(fetch.join("zh.json")).not_to exist
  end

  it "writes each language to its own file" do
    flower_flag
    create(:flag, entry: create(:entry, language: "pt"))

    names = fetch.glob("*.json").map { it.basename.to_s }
    expect(names).to contain_exactly("pt.json", "zh.json")
  end

  def write_resolution(dir, resolution)
    sheet = Flags::Sheet.new(dir.join("zh.json"))
    sheet.flags.each { it["resolution"] = resolution }
    sheet.write
  end

  it "keeps a resolution written for a flag still open" do
    flower_flag
    write_resolution(dir = fetch, "No change")

    flag = words(fetch(dir)).sole["flags"].sole
    expect(flag["resolution"]).to eq("No change")
  end

  it "drops a file once its language has no open flags" do
    flag = flower_flag
    dir = fetch
    flag.destroy!

    expect(fetch(dir).join("zh.json")).not_to exist
  end

  it "says what it wrote" do
    flower_flag
    dir = Pathname(Dir.mktmpdir)

    lines = described_class.call(dir, connect:)
    expect(lines).to eq(["1 flags on 1 words → #{dir.join("zh.json")}"])
  end
end
