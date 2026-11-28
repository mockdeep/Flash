# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::DictionaryLinks do
  def render_links(language, headword = "花")
    Capybara.string(described_class.new(language:, headword:).call)
  end

  it "links to the headword's Wiktionary section" do
    expect(render_links("pt", "casa")).to have_link(
      "Wiktionary", href: "https://en.wiktionary.org/wiki/casa#Portuguese"
    )
  end

  it "uses Wiktionary's name for a language it files otherwise" do
    expect(render_links("fil", "bahay")).to have_link(
      "Wiktionary", href: "https://en.wiktionary.org/wiki/bahay#Tagalog"
    )
  end

  it "escapes the headword" do
    expect(render_links("zh")).to have_link(
      "Wiktionary", href: "https://en.wiktionary.org/wiki/%E8%8A%B1#Chinese"
    )
  end

  it "links Mandarin to MDBG" do
    expect(render_links("zh")).to have_link("MDBG")
  end

  it "links no other language to MDBG" do
    expect(render_links("pt", "casa")).to have_no_link("MDBG")
  end
end
