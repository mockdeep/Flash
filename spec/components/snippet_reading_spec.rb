# frozen_string_literal: true

RSpec.describe Components::SnippetReading, type: :view do
  # With no snippet, the page holds just the source.
  def render_for(
    *snippets,
    source: create(:source),
    number: 1,
    **deck_attributes
  )
    word_list = source.word_list
    deck = create(:reading_deck, word_list:, **deck_attributes)
    pages = ReadingPages.new(snippets:, language: source.language)
    page = pages.page(number) || ReadingPages::Page.new(number: 1, lines: [])
    Capybara.string(view.render(described_class.new(pages:, page:, deck:)))
  end

  def render_text(...)
    Capybara.string(render_for(...).native.to_html.gsub(%r{<rt>.*?</rt>}, ""))
  end

  def texts_of(page, selector) = page.all(selector).map(&:text)

  def word(text, reading, gloss: "gloss")
    entry = create(:entry, headword: text, reading:)
    sense = create(:sense, entry:, gloss:)
    { "text" => text, "sense_id" => sense.id }
  end

  def snippet_with(body, *token_lists)
    snippet = create(:snippet, body:)
    lines = Snippets::SplitSentences.call(body, snippet.language)
    token_lists.zip(lines).each.with_index do |(tokens, line), position|
      create(:snippet_sentence, snippet:, position:, tokens:, body: line)
    end
    snippet
  end

  def portuguese_snippet(article: nil)
    source = create(:source, word_list: create(:word_list, language: "pt"))
    entry =
      create(:entry, language: "pt", headword: "casa", reading: nil, article:)
    sense = create(:sense, entry:, gloss: "house")
    snippet = create(:snippet, source:, body: "A casa.")
    tokens = [{ "text" => "A" }, { "text" => "casa", "sense_id" => sense.id }]
    create(:snippet_sentence, snippet:, tokens:, body: "A casa.")
    render_for(snippet, source:)
  end

  def body_snippet(script:, traditional: "體")
    entry = create(:entry, headword: "体", reading: "tǐ")
    sense = create(:sense, entry:, gloss: "body", traditional:)
    tokens = [{ "text" => "體", "sense_id" => sense.id }]
    render_text(snippet_with("體", tokens), script:)
  end

  def love_snippet
    snippet_with("我爱。", [word("我", "wǒ"), word("爱", "ài"), { "text" => "。" }])
  end

  def two_line_snippet
    words = [word("我", "wǒ"), word("你", "nǐ"), word("他", "tā")]
    snippet_with("我。\n\n你。他。", *words.map { |w| [w, { "text" => "。" }] })
  end

  it "shows the source's title" do
    page = render_for(source: create(:source, title: "春节"))

    expect(page).to have_css("h2", text: "春节")
  end

  it "leaves out the source title's translation" do
    page = render_for(source: create(:source, title_translation: "Spring"))

    expect(page).to have_no_css("h2 .translation")
  end

  def front_matter(role, text, reading, **attributes)
    snippet = snippet_with("爱。", [word("爱", "ài")])
    source = snippet.source
    source.update!(attributes)
    tokens = [word(text, reading)]
    create(
      :snippet_sentence, snippet: nil, source:, role:, body: text, tokens:
    )
    render_for(snippet, source:)
  end

  it "marks each word of the source's title apart" do
    page = front_matter("title", "春节", "chūnjié", title: "春节")

    expect(page).to have_css("h2 .reading-snippet__word", text: "春节")
  end

  it "marks each word of the source's author apart" do
    page = front_matter("author", "鲁迅", "Lǔxùn", author: "鲁迅")

    author = ".reading-snippets__author .reading-snippet__word"
    expect(page).to have_css(author, text: "鲁迅")
  end

  def headed_snippet
    snippet = snippet_with("爱。", [word("爱", "ài")])
    snippet.update!(heading: "春节", heading_translation: "Spring")
    tokens = [word("春节", "chūnjié")]
    create(:snippet_sentence, snippet:, role: "heading", body: "春节", tokens:)
    snippet
  end

  it "leaves out the heading's translation, its words being looked up" do
    page = render_for(headed_snippet)

    expect(page).to have_no_css("h3 .translation")
  end

  def two_snippets
    [
      snippet_with("我。", [word("我", "wǒ"), { "text" => "。" }]),
      snippet_with("你。", [word("你", "nǐ"), { "text" => "。" }]),
    ]
  end

  it "shows only the page's own snippet" do
    page = render_text(*two_snippets, number: 2)

    expect(texts_of(page, ".reading-snippet > p")).to eq(["你。"])
  end

  it "shows the source on the first page only" do
    source = create(:source, title: "春节")
    page = render_for(*two_snippets, number: 2, source:)

    expect(page).to have_no_css("h2", text: "春节")
  end

  it "counts the pages" do
    page = render_for(*two_snippets)

    expect(page).to have_css(".reading-pages__count", text: "Page 1 of 2")
  end

  it "links to the next page" do
    page = render_for(*two_snippets)

    expect(page).to have_link("Next →")
  end

  it "turns to the next page from its first token" do
    snippets = two_snippets
    page = render_for(*snippets)

    href = /sentence=#{snippets.last.sentences.first.id}&token=0/
    expect(page).to have_link("Next →", href:)
  end

  it "turns to the next page with the right arrow" do
    page = render_for(*two_snippets)

    expect(page).to have_css("a[data-hotkey='ArrowRight']", text: "Next →")
  end

  it "has no way back from the first page" do
    page = render_for(*two_snippets)

    expect(page).to have_no_link("← Back")
  end

  it "links back from a later page" do
    page = render_for(*two_snippets, number: 2)

    expect(page).to have_link("← Back")
  end

  it "has no way on from the last page" do
    page = render_for(*two_snippets, number: 2)

    expect(page).to have_no_link("Next →")
  end

  it "turns pages inside the reading frame" do
    page = render_for(*two_snippets)

    expect(page).to have_css("turbo-frame#reading .reading-pages")
  end

  it "marks each word of the heading apart" do
    page = render_text(headed_snippet)

    expect(page).to have_css("h3 .reading-snippet__word", text: "春节")
  end

  it "keeps the heading's words out of the body" do
    page = render_text(headed_snippet)

    expect(texts_of(page, ".reading-snippet p:not([class])")).to eq(["爱。"])
  end

  it "leaves out the heading when there is none" do
    page = render_for(build(:snippet, heading: ""))

    expect(page).to have_no_css(".reading-snippet h3")
  end

  it "shows the author when there is one" do
    page = render_for(source: create(:source, author: "鲁迅"))

    expect(page).to have_css(".reading-snippets__author", text: "鲁迅")
  end

  it "leaves out the author when there is none" do
    page = render_for(source: create(:source, author: ""))

    expect(page).to have_no_css(".reading-snippets__author")
  end

  it "credits the source" do
    page = render_for(source: create(:source, license: "public_domain"))

    expect(page).to have_css(".reading-snippets__credit", text: "Public domain")
  end

  it "describes the source when it has a description" do
    page = render_for(source: create(:source, description: "A tale."))

    expect(page).to have_css(".reading-snippets__description", text: "A tale.")
  end

  it "leaves out the description when there is none" do
    page = render_for(source: create(:source))

    expect(page).to have_no_css(".reading-snippets__description")
  end

  it "shows each line of the body as its own paragraph" do
    page = render_text(two_line_snippet)

    paragraphs = texts_of(page, ".reading-snippet p:not([class])")

    expect(paragraphs).to eq(["我。", "你。他。"])
  end

  def render_scored(**score)
    snippet = snippet_with("爱。", [word("爱", "ài")])
    create(:skill_score, sense: Sense.sole, **score) if score.any?
    render_for(snippet)
  end

  it "gives each word its reading" do
    page = render_for(love_snippet)

    expect(texts_of(page, "rt")).to eq(["wǒ", "ài"])
  end

  it "marks a word never studied as new" do
    page = render_scored

    expect(page).to have_css(".reading-snippet__word--new")
  end

  it "marks a word studied but never seen as new" do
    page = render_scored(view_count: 0)

    expect(page).to have_css(".reading-snippet__word--new")
  end

  it "marks a word with no streak as missed" do
    page = render_scored(view_count: 1, correct_streak: 0)

    expect(page).to have_css(".reading-snippet__word--missed")
  end

  it "marks a finished word as done" do
    page = render_scored(view_count: 4, correct_streak: 4)

    expect(page).to have_css(".reading-snippet__word--done")
  end

  it "marks a done word's popover done" do
    page = render_scored(view_count: 4, correct_streak: 4)

    expect(page).to have_css("[popover].reading-snippet__lookup--done")
  end

  it "leaves the popover of a word part way there not done" do
    page = render_scored(view_count: 2, correct_streak: 1)

    expect(page).to have_no_css(".reading-snippet__lookup--done")
  end

  it "leaves a word short of finished unmarked" do
    page = render_scored(view_count: 1, correct_streak: 1)

    word = page.find(".reading-snippet__word")
    expect(word[:class]).to eq("reading-snippet__word")
  end

  it "reads only the deck owner's scores" do
    user = create(:user)
    page = render_scored(user:, view_count: 1, correct_streak: 1)

    expect(page).to have_css(".reading-snippet__word--new")
  end

  it "marks each word apart" do
    page = render_text(love_snippet)

    expect(texts_of(page, "ruby")).to eq(["我", "爱"])
  end

  it "leaves punctuation out of the words" do
    page = render_text(love_snippet)

    expect(page).to have_css("p", exact_text: "我爱。")
  end

  it "keeps the spaces of a text written with them" do
    page = portuguese_snippet

    expect(page).to have_css("p", exact_text: "A casa.")
  end

  it "shows no readings in a language without them" do
    page = portuguese_snippet

    expect(page).to have_no_css(".reading-snippets--readings")
  end

  it "marks no breaks in a text written with spaces" do
    page = portuguese_snippet

    expect(page).to have_no_css("wbr")
  end

  it "shows only the gloss in a language without readings" do
    page = portuguese_snippet

    expect(page).to have_no_css(".reading-snippet__lookup-label")
  end

  it "shows a noun with its article over the gloss" do
    page = portuguese_snippet(article: "a")

    expect(page).to have_css(".reading-snippet__lookup-label", text: "a casa")
  end

  def abbreviated_snippet
    source = create(:source, word_list: create(:word_list, language: "pt"))
    entry = create(:entry, language: "pt", headword: "Dona", reading: nil)
    sense = create(:sense, entry:, gloss: "Ms.")
    snippet = create(:snippet, source:, body: "D.")
    tokens = [{ "text" => "D.", "sense_id" => sense.id }]
    create(:snippet_sentence, snippet:, tokens:, body: "D.")
    render_for(snippet, source:)
  end

  it "keeps an abbreviation as written in the text" do
    page = abbreviated_snippet

    expect(page).to have_css(".reading-snippet__word", text: "D.")
  end

  it "shows an abbreviation written out over the gloss" do
    page = abbreviated_snippet

    expect(page).to have_css(".reading-snippet__lookup-label", text: "Dona")
  end

  def skipped_snippet(skip)
    source = create(:source, word_list: create(:word_list, language: "pt"))
    snippet = create(:snippet, source:, body: "Inácia.")
    tokens = [{ "text" => "Inácia", skip: }]
    create(:snippet_sentence, snippet:, tokens:, body: "Inácia.")
    render_for(snippet, source:)
  end

  it "says a skipped name is a name" do
    page = skipped_snippet("name")

    expect(page).to have_css(".reading-snippet__lookup", exact_text: "name")
  end

  it "says a skipped foreign word is in another language" do
    page = skipped_snippet("foreign")

    expect(page).to have_css(
      ".reading-snippet__lookup",
      exact_text: "in another language",
    )
  end

  it "offers to star a word in its popover" do
    page = render_for(snippet_with("爱。", [word("爱", "ài")]))

    expect(page).to have_css("[popover] button", text: "☆")
  end

  it "offers to unstar a starred word" do
    create(:star, user: default_user, headword: "爱")
    page = render_for(snippet_with("爱。", [word("爱", "ài")]))

    expect(page).to have_css("[popover] button", text: "★")
  end

  it "marks each star with its headword" do
    page = render_for(snippet_with("爱。", [word("爱", "ài")]))

    expect(page).to have_css(".reading-snippet__star[data-star-headword='爱']")
  end

  it "offers no star to a guest" do
    guest = create(:user, :guest)
    page = render_for(snippet_with("爱。", [word("爱", "ài")]), user: guest)

    expect(page).to have_no_css(".reading-snippet__star")
  end

  it "offers no flag to a guest" do
    guest = create(:user, :guest)
    page = render_for(snippet_with("爱。", [word("爱", "ài")]), user: guest)

    expect(page).to have_no_css(".reading-snippet__flag")
  end

  it "offers no flag for a skipped word" do
    page = skipped_snippet("name")

    expect(page).to have_no_css(".reading-snippet__flag")
  end

  it "offers no star for a skipped word" do
    page = skipped_snippet("name")

    expect(page).to have_no_css(".reading-snippet__star")
  end

  it "says a skipped emoticon is one" do
    page = skipped_snippet("emoticon")

    expect(page).to have_css(".reading-snippet__lookup", exact_text: "emoticon")
  end

  it "says a skipped numeral is a Roman numeral" do
    page = skipped_snippet("numeral")

    expect(page)
      .to have_css(".reading-snippet__lookup", exact_text: "Roman numeral")
  end

  it "opens a skipped word's popover from the word" do
    page = skipped_snippet("name")

    target = page.find("button")[:popovertarget]
    expect(target).to eq(page.find(".reading-snippet__lookup")[:id])
  end

  it "gives a skipped word no state" do
    page = skipped_snippet("name")

    expect(page.find("button")[:class]).to eq("reading-snippet__word")
  end

  it "offers no restudy for a skipped word" do
    page = skipped_snippet("name")

    expect(page).to have_no_css(".reading-snippet__restudy")
  end

  it "records nothing for a skipped word" do
    page = skipped_snippet("name")

    expect(page).to have_no_css("button[data-action]")
  end

  it "shows each word's reading and gloss in its popover" do
    page = render_for(snippet_with("爱。", [word("爱", "ài", gloss: "love")]))

    expect(page).to have_css(".reading-snippet__lookup", text: "àilove")
  end

  it "opens the word's own popover from the word" do
    page = render_for(love_snippet)

    targets = page.all(".reading-snippet__word").pluck("popovertarget")
    expect(targets).to eq(page.all(".reading-snippet__lookup").pluck("id"))
  end

  def repeated_snippet(first, second)
    entry = create(:entry, language: "pt", headword: "casa", reading: nil)
    sense = create(:sense, entry:, gloss: "house")
    source = create(:source, word_list: create(:word_list, language: "pt"))
    body = "#{first} #{second}."
    snippet = create(:snippet, source:, body:)
    tokens = [first, second].map { { "text" => it, "sense_id" => sense.id } }
    create(:snippet_sentence, snippet:, tokens:, body:)
    render_for(snippet, source:)
  end

  it "shares one popover between places that write a word alike" do
    page = repeated_snippet("Casa", "casa")

    expect(page).to have_css(".reading-snippet__lookup", count: 1)
  end

  it "opens the shared popover from every place the word is written" do
    page = repeated_snippet("Casa", "casa")

    targets = page.all(".reading-snippet__word").pluck("popovertarget")
    expect(targets).to eq([page.find(".reading-snippet__lookup")[:id]] * 2)
  end

  it "keeps a popover per spelling of a word" do
    page = repeated_snippet("casa", "cása")

    expect(page).to have_css(".reading-snippet__lookup", count: 2)
  end

  def repeated_name_snippet
    source = create(:source, word_list: create(:word_list, language: "pt"))
    snippet = create(:snippet, source:, body: "Inácia, Inácia.")
    tokens = [{ "text" => "Inácia", "skip" => "name" }] * 2
    create(:snippet_sentence, snippet:, tokens:, body: "Inácia, Inácia.")
    render_for(snippet, source:)
  end

  it "shares one popover between places that write a skipped word alike" do
    page = repeated_name_snippet

    expect(page).to have_css(".reading-snippet__lookup", count: 1)
  end

  it "renders a shared popover after the first line using it" do
    word = word("我", "wǒ")
    tokens = [word, { "text" => "。" }]
    page = render_for(snippet_with("我。\n\n我。", tokens, tokens))

    expect(page).to have_css("p + [popover] + p")
  end

  it "passes the word's sense to its restudy button" do
    snippet = snippet_with("爱。", [word("爱", "ài")])
    page = render_for(snippet)

    sense_id = snippet.sentences.first.tokens.first["sense_id"]
    restudy = page.find(".reading-snippet__restudy")
    expect(restudy["data-miss-sense-id-param"]).to eq(sense_id.to_s)
  end

  it "records a view and places the flag when the word is clicked" do
    page = render_for(snippet_with("爱。", [word("爱", "ài")]))

    word = page.find(".reading-snippet__word")
    expect(word["data-action"]).to eq("miss#view flag#place")
  end

  it "tells the flag which sentence the word is in" do
    snippet = snippet_with("爱。", [word("爱", "ài")])
    page = render_for(snippet)

    word = page.find(".reading-snippet__word")
    sentence_id = snippet.sentences.first.id.to_s
    expect(word["data-flag-sentence-param"]).to eq(sentence_id)
  end

  it "tells the flag which token the word is" do
    tokens = [word("我", "wǒ"), word("爱", "ài")]
    page = render_for(snippet_with("我爱。", tokens))

    word = page.all(".reading-snippet__word").last
    expect(word["data-flag-token-param"]).to eq("1")
  end

  it "tells the flag which popover the word opens" do
    page = render_for(snippet_with("爱。", [word("爱", "ài")]))

    word = page.find(".reading-snippet__word")
    expect(word["data-flag-lookup-param"]).to eq(word["popovertarget"])
  end

  it "gives each word's popover a flag" do
    page = render_for(snippet_with("爱。", [word("爱", "ài")]))

    expect(page).to have_css(".reading-snippet__lookup #lookup-1-flag-form")
  end

  it "passes the word's sense to its view" do
    snippet = snippet_with("爱。", [word("爱", "ài")])
    page = render_for(snippet)

    sense_id = snippet.sentences.first.tokens.first["sense_id"]
    word = page.find(".reading-snippet__word")
    expect(word["data-miss-sense-id-param"]).to eq(sense_id.to_s)
  end

  it "marks the word with its sense" do
    snippet = snippet_with("爱。", [word("爱", "ài")])
    page = render_for(snippet)

    sense_id = snippet.sentences.first.tokens.first["sense_id"]
    word = page.find(".reading-snippet__word")
    expect(word["data-sense-id"]).to eq(sense_id.to_s)
  end

  it "marks the popover with its word's sense" do
    snippet = snippet_with("爱。", [word("爱", "ài")])
    page = render_for(snippet)

    sense_id = snippet.sentences.first.tokens.first["sense_id"]
    expect(page).to have_css("[popover][data-sense-id='#{sense_id}']")
  end

  it "sends misses to the deck" do
    page = render_for(love_snippet)

    url = "/decks/#{Deck.sole.id}/misses"
    expect(page).to have_css("[data-miss-url-value='#{url}']")
  end

  it "writes a word in simplified on a simplified deck" do
    page = body_snippet(script: "simplified")

    expect(page).to have_css(".reading-snippet__word", text: "体")
  end

  it "writes a word in traditional on a traditional deck" do
    page = body_snippet(script: "traditional")

    expect(page).to have_css(".reading-snippet__word", text: "體")
  end

  it "writes a word with no traditional form as its headword" do
    page = body_snippet(script: "traditional", traditional: nil)

    expect(page).to have_css(".reading-snippet__word", text: "体")
  end

  it "keeps a word's text in a language without traditional forms" do
    page = portuguese_snippet

    expect(page).to have_css(".reading-snippet__word", text: "casa")
  end
end
