# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::ExampleSentence, type: :view do
  def render_example
    sense = create(:sense)
    tokens = [
      { "text" => "A", "sense_id" => create(:sense).id },
      { "text" => "casa", "sense_id" => sense.id },
    ]
    sentence = create(:snippet_sentence, tokens:, body: "A casa.")
    Capybara.string(view.render(described_class.new(sentence:, sense:)))
  end

  it "keeps the sentence as written" do
    expect(render_example).to have_css("q", exact_text: "A casa.")
  end

  it "marks the sense's word" do
    expect(render_example).to have_css("mark", exact_text: "casa")
  end

  it "marks no other word" do
    expect(render_example).to have_css("mark", count: 1)
  end

  it "names the text it comes from" do
    expect(render_example).to have_css(
      "cite",
      text: SnippetSentence.sole.source.title,
    )
  end
end
