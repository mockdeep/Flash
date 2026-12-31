# Flash - Project Documentation

## Maintenance

When adding new features, controllers, actions, views, or CSS files, update the relevant sections of this file (file tree, data model, CSS organization, important notes, etc.) to keep it accurate.

## Overview

Flash is a flashcard study application built with Ruby on Rails that uses spaced repetition to help users learn and retain information. The app features a distinctive "Terminal Scholar" design aesthetic and uses Phlex for view rendering instead of ERB.

**Tech Stack:**
- Ruby on Rails 8.1.3
- PostgreSQL database
- Phlex for HTML views
- Creem for payment processing
- Hotwire (Turbo + Stimulus)
- Solid Queue for background jobs (Mission Control dashboard)
- Solid Cable for Action Cable (database-backed, no Redis)
- pnpm for JavaScript package management

## Design Philosophy

### Terminal Scholar Aesthetic

Flash has a **bold, distinctive visual identity** called "Terminal Scholar" that avoids generic web app aesthetics:

**Core Design Principles:**
- **No rounded corners** - Everything uses `border-radius: 0` for an angular, academic feel
- **Offset shadows** - Signature look with layered shadows that give depth without softness
- **Warm earth tones** - Primary color palette based on chocolate browns and warm ambers
- **Bold borders** - 3-4px borders throughout, never subtle 1px borders
- **Striped accents** - Repeating gradient patterns for decorative elements
- **Serif + Sans combination** - DM Serif Display for headings, Manrope for body, JetBrains Mono for code/labels

**Color Palette:**
```css
/* Primary Colors */
--color-primary: #d2691e;        /* Chocolate */
--color-primary-dark: #b8531a;
--color-primary-light: #f5dcc8;
--color-secondary: #2c5f4f;      /* Forest green */
--color-accent: #e6a94e;         /* Amber */

/* Backgrounds */
--color-bg: #fdf8f3;             /* Warm off-white */
--color-bg-subtle: #f5ede2;      /* Cream */
--color-bg-elevated: #fefcfa;    /* Nearly white */

/* Text */
--color-text: #2a2420;           /* Dark brown */
--color-text-secondary: #5a4f47;
--color-text-muted: #8a7f77;

/* Borders */
--color-border: #d4c4b0;
--color-border-medium: #b8a895;
--color-border-dark: #8a7f77;
```

**Typography:**
- **Display/Headings**: 'DM Serif Display' - Elegant serif for titles
- **Body Text**: 'Manrope' - Clean sans-serif for readability
- **Labels/Code**: 'JetBrains Mono' - Monospace for technical elements

### Design Patterns

**Card Pattern:**
```css
.card {
  background: #fefcfa;
  border: 4px solid #d4c4b0;
  border-radius: 0;
  padding: 2.5rem;
  box-shadow:
    8px 8px 0 -2px #fdf8f3,
    8px 8px 0 0 #b8a895,
    0 8px 24px rgba(42, 36, 32, 0.12);
}
```

**Button Pattern:**
```css
.button-primary {
  background: #d2691e;
  border: 3px solid #b8531a;
  border-radius: 0;
  box-shadow:
    5px 5px 0 -2px #fdf8f3,
    5px 5px 0 0 #b8531a,
    0 4px 12px rgba(210, 105, 30, 0.25);
}

.button-primary:hover {
  transform: translate(-2px, -2px);
  box-shadow:
    7px 7px 0 -2px #fdf8f3,
    7px 7px 0 0 #8b4513,
    0 6px 20px rgba(210, 105, 30, 0.35);
}

.button-primary:active {
  transform: translate(2px, 2px);
  box-shadow:
    3px 3px 0 -2px #fdf8f3,
    3px 3px 0 0 #b8531a,
    0 2px 8px rgba(210, 105, 30, 0.2);
}
```

**Striped Accent:**
```css
.accent-stripe {
  background: repeating-linear-gradient(
    90deg,
    #d2691e,
    #d2691e 12px,
    #b8531a 12px,
    #b8531a 24px
  );
}
```

## Architecture

### View Layer - Phlex

Flash uses **Phlex** instead of ERB for all views. Phlex is a Ruby DSL for building HTML components.

**Key Patterns:**

1. **All views inherit from `Views::Base`:**
```ruby
module Views
  module Pages
    class Show < Views::Base
      def view_template
        div(class: "container") do
          h1 { "Title" }
        end
      end
    end
  end
end
```

2. **No CSS classes in markup unless necessary** - We extract styles to dedicated CSS files

3. **Use heredocs for long text blocks:**
```ruby
p do
  <<~TEXT
    This is a long paragraph of text that would be hard to read
    if it was all on one line with plain() calls.
  TEXT
end
```

4. **Use `plain()` only when mixing text with other elements:**
```ruby
# Good
p { "Simple text" }

# Good
p do
  strong { "Bold:" }
  plain(" regular text after")
end

# Bad - unnecessary plain() wrapper
p do
  plain("Simple text")
end
```

5. **Component helpers in base:**
```ruby
# app/components/base.rb
module Components
  class Base < Phlex::HTML
    include Phlex::Rails::Helpers::ButtonTo
    include Phlex::Rails::Helpers::FormWith
    include Phlex::Rails::Helpers::ImageTag
    include Phlex::Rails::Helpers::LinkTo
    include Phlex::Rails::Helpers::MailTo
    # ... etc

    register_value_helper :current_user
  end
end
```

### Styling Approach

**CSS Organization** (all included via the layout):
- `accent-box.css` - `.accent-box` callouts (milestones, deck finished, empty states)
- `application.css` - Base styles, resets, common patterns, global `a:visited`, and the `/guide` page (`.guide*`)
- `auth.css` - Authentication pages (sign in / account)
- `button.css` - `.button` base and variants (`button_class` modifiers: compact / primary / ghost / secondary / danger / disabled)
- `card.css` - Generic `.card` container pattern
- `catalog.css` - Public deck catalog (rail-card extras: owner, card count, Try) + preview (`.catalog-show-*` reused by the share-link preview at `/shared/:token`)
- `custom.css` - Scratch space for ad-hoc overrides
- `decks.css` - Deck listing, deck form, deck-show page, the starred words page (`.starred-word*`) and the flags page, which reuses it (`.flag__*`) (`.deck-show-*` action row, scrolling cards box and the complete, reset and delete boxes; `.deck-share-url` link row; `.rail-heat` on a language card; `.section-selector` on section pages and `.section-map-link` in a language rail's heading, also its Starred and Flagged links and the map page's). The deck-show header and meta line reuse `catalog.css`'s `.catalog-show-*` classes
- `demo-banner.css` - Demo-mode banner
- `dialog.css` - Modal dialog component styles (`.dialog`, `.dialog__header`, etc.)
- `edit-card.css` - Edit card trigger button and form layout within the dialog (also the study-goal dialog's four goal-mode forms, toggled with `:has()`)
- `flash.css` - Study/flashcard core (card front and its new-word tag (`.card-front__new`), the settings menus (`.study-settings`, `.study-menu`) in the `.study-bar` beside the tabs, star and flag (`.card-flag`, `.flag-popover`, `.flag-form`), answers grid, `.card-reading`, the Study | Read `.study-tabs` (with `--nudge`, a marching stripe under the tab to switch to) and `.reading-snippet` on the Read tab, with its lookup popovers and their star, flag and Restudy button, and its `.reading-pages` Back / Next row)
- `layout.css` - Header, footer, navigation, and the header's account menu (`.account-menu`)
- `music-study.css` - Mic-driven music study UI
- `price-display.css` - `.price-display` component
- `reading-map.css` - A language's reading map (`.reading-map`: the scrolling box, its canvas, the drawing's ring lines and links, nodes, chips and heat)
- `pricing.css` - Pricing page
- `subscription.css` - Subscription page
- `table.css` - Generic `.table` pattern (catalog preview, deck cards); `.table__actions` lines up a cell's buttons
- `welcome.css` - Landing page styles

**Key Principles:**
- Separate CSS files per major section
- Include all stylesheets in layout
- Avoid inline styles
- Use CSS custom properties (variables) for colors
- Mobile-first responsive design with media queries

### Data Model

**Two content models, one card table.** Basic and Music decks are **flat**: the card owns its content (`front`, `back`, `category`, `reading`, `example_front`, `example_back`) and its progress counters directly, with `card_distractors` rows for decoys. Language decks still keep content in a shared, neutral **word list** of items and pairings — `LanguageCard` overrides the column readers to go through its `item`. `Deck#flat_cards?` is the switch between them. The language side is slated to leave the item layer too, at which point the item machinery goes away entirely.

**Core Models:**
- `User` - Authentication. Has `decks_section` (the section page last viewed, e.g. `"mandarin"`), `username` (unique, `/\A[a-zA-Z0-9_.]+\z/` — letters, digits, `_`, `.`), `role` (`"user"` / `"admin"` / `"guest"`), `study_goal`, `time_zone`. `has_many :word_lists`, `has_many :sources` (through word_lists), `has_many :decks` (**direct** — every deck carries `user_id`), `has_one :subscription`.
- `WordList` - A selection of language study content, reusable across decks. `belongs_to :user`, `has_many :items`, `has_many :decks`, `has_one :source` (and its `snippets`). `name` unique per user. Requires a `language` code. Not STI: Basic and Music left this layer for flat cards, so every word list is language content, and the compendium distinguishes kinds (HSK level, chapter, curated) by column rather than by class. `curriculum` (boolean) marks a list whose words a text keeps whole (the seven `Mandarin HSK3.0 Level N` lists; see `Snippets::CurriculumWords`). For the reading map (not built yet; nothing reads these) it has a `visibility` (`"private"` by default, or `"public"`; `#publicly_visible?`), a `level` (its band; see Reading Map Levels) and an `angle` (see Reading Map Angles). A list with a source can be made public only once the source's license is `shareable?` and it has a finished snippet; the rule is checked when `visibility` changes, so a public list stays valid whatever becomes of its source.
- `WordListLink` - A line on the reading map between two word lists (`word_list`, `linked_word_list`) with its `strength`. A pair is stored once, the lower list id first (a check constraint), and goes with either list. In the compendium snapshot, so it syncs.
- `Item` - One neutral term. Has `side` (`"Front"` / `"Back"`), `text`, and (Front-side) `category`, `reading`, `example`, `paired_example`. Belongs to a word list; unique on `[word_list_id, side, text]`. Front↔back meaning is expressed through `Pairing`; distractor candidates through `ItemDistractor`. `#glosses` returns the paired Back texts in authored order.
- `Pairing` - Join between a Front `item` and a Back `paired_item` (one row per gloss).
- `ItemDistractor` - Join marking a Back item as a preset distractor for a Front `item`. The language-side counterpart of `CardDistractor`.
- `CardDistractor` - A wrong-answer option owned directly by a flat card (uploaded presets and remembered study misses). Unique on `[card_id, text]`.
- `Deck` (STI base) - A study form. `belongs_to :user` and `belongs_to :word_list` — required *unless* `flat_cards?`, forbidden *if* it is (the presence/absence pair is what keeps the two content models apart). `has_many :snippets` through the word_list, oldest first (none on flat decks). Flat families own a `name` column (unique per user); language decks delegate `name` to the word_list, and the `ordered` scope COALESCEs the two. A deck over a source covers the whole source (`User#reading_deck_over`), its Read tab paging through every snippet. A user has one deck per word_list. Has `visibility` (`"public"` / `"private"`), `round` (default 1, current study round), `source_deck_id` (the deck a Basic/Music catalog copy came from), `distractor_pool` (`"category"` / `"preset"` / `"none"`, NOT NULL — set by the importer), `ordered`, `study_goal`, `last_studied_at`, nullable `share_token`, `script` (`"simplified"` / `"traditional"`, assigned `"simplified"` by the model and read only by language decks; a Mandarin deck's is picked from the study page's Characters menu, `Components::ScriptOptions` → `DeckScriptsController#update`, which reloads the study page), and `goal_mode` (`"none"` / `"session"` / `"target"` / `"due"`) with its target (`target_date`, and on a deck over a text an optional `target_snippet` — "finish the deck, or up to a chapter, by date"; see Target Dates). In `"none"` mode the study page shows a plain "N studied today" count with a "set goal" button instead of the progress bar, and never shows the milestone. In `"due"` mode ("All due cards") the goal is every card in today's study pool, new ones included: `StudyDay#study_goal` is the day's count plus `Deck#due_count` (the pool's size), so the bar fills as right answers send cards into their waits. It is met once the pool is empty, where the come-back-later or Deck Finished note stands in for the milestone, which never shows.
- `Card` (STI base) - `belongs_to :deck`, `belongs_to :item` (nullable — flat cards have none), `belongs_to :source_card` (catalog-copy provenance). `has_many :card_distractors`. Owns the content columns and the progress counters (`correct_count`, `correct_streak`, `view_count`, plus `last_correct_at`, which language decks keep on `skill_scores` alongside the same counters), and holds the score handle (`record_correct!`, `record_miss!`, `record_view!`). `normalizes :back` is the single back-joining rule. Unique on `[deck_id, front]` where `front` is present.
- `StudyDay` - What a deck studied on one day (`studied_on`, in the owner's time zone), unique on `[deck_id, studied_on]`. `completed_count` counts the current batch and drives the progress bar: every card studied in `"none"`, `"session"` and `"target"` mode, right answers in `"due"` mode (see Day Counts); the milestone's "Keep Going" starts a new batch by resetting it to 0 (and, under a target date, sizing the batch to lower tomorrow's goal by one). `goal` holds the day's goal worked out from a target date (nil without one; `#study_goal` falls back to the deck's). `deck.study_days.today` finds or creates the row.
- `Subscription` - Payment/subscription info, belongs to user.
- `Snippet` - One section of a source, feeding the source's word_list (`belongs_to :source`, required; destroyed with it; `word_list` is the source's). Has an optional `heading` (and its `heading_translation`) and a `body`, kept as written; `#title` joins the source's title and the heading for reports, and `#label` is what a learner picks it by (its heading, else "Section N"). The heading is also a sentence of its own (role `heading`, first in the snippet), so its words are processed and get cards like the body's; `#heading_paragraph` gives it with that sentence, and `#paragraphs` leaves it out. `#sentences_with_front_matter` is its sentences after its source's front matter: what processing (`snippets:process ID=…`), review, Finish, Spell and Attach work through, so the source's title and author are done along with whichever snippet comes first. The body is capped at `Snippet::MAX_BODY` characters (processing costs LLM calls per sentence). `has_many :sentences`, ordered by `position`. `status` is its place in the pipeline (`Snippet::STATUSES`), set by each step rather than worked out from its sentences: `new` from `Snippets::Create`, `processing` once `Snippets::Process` segments a sentence of it, `review` once every sentence is resolved and its pronouns glossed (or after a `Snippets::Review` edit), and `finished` from `Snippets::Finish`. Pages showing the text read `.finished` (`Deck#finished_snippets`), so they load no sentences to decide. Admins add snippets from a source's page (`/sources/:id/snippets/new`, `SnippetsController`, `Snippets::Create`), in production or locally; processing happens locally.
- `Source` - Where a word_list's snippets come from (an article, a book, a drawer of scraps), one per word_list (`belongs_to :word_list`, unique; `WordList has_one :source`). Holds what its snippets share: `title` (and its optional `title_translation`, which `Deck#name_translation` returns, shown under the deck's name wherever it appears), `author`, `source_url`, a `script` (`"simplified"` by default, or `"traditional"`, chosen on the sources form; `#traditional?` for a Mandarin source that says so; a text mixing the two stays simplified, since only a traditional source's spellings count for `Snippets::Spell`), a `license` (a key of `Source::LICENSES`, defaulting to `all_rights_reserved`; `#shareable?` decides who else may read it), and an optional `description`: a few sentences about the work, and how this copy differs from the printed one where it does (`Components::SourceDescription`, on the source's page, in the catalog preview's Source block and under the credit on the Read tab's first page). Nothing in the app sets it: it is set locally and goes up with `compendium:push`. `has_many :snippets`, oldest first, `has_many :readers` (`SourceReader`), and `has_many :front_matter`: its title and author as sentences of their own (`SnippetSentence`), made by `Sources::Create`. `#readable_by?(user)`: the list's owner, a reader let in, or anyone when the license is `shareable?` (`.readable_by(user)` in SQL). `#status` is `:new` or `:finished` when every snippet and its front matter is, and `:in_progress` otherwise; `#studyable?` once any snippet is studyable (its `studyable_snippets`, loaded for a whole list of sources at once). Its list must be in a language snippets can be processed in (`Language`: Mandarin, Portuguese, Filipino, Spanish or Japanese, chosen on the sources form), which `#language` returns. Admins add sources at `/sources` (`SourcesController`, `Sources::Create`, which makes the word_list, named after the source's title).
- `SourceListing` - A source an admin has listed in the catalog (`source.listing`, `#listed?`, `Source.listed`), unique on `source_id`. Production-only, like `SourceReader`: publishing decides who sees the content rather than being part of it, so it never syncs, and a push that deletes a source reports the listing it takes.
- `PushSubscription` - One user's notifications on one browser (`user.push_subscriptions`): the browser's `endpoint` and keys, unique on `[endpoint, user_id]`, since users who share a browser share its endpoint. Only the account in use on a browser gets notifications there, not the others signed in on it (see Account switcher): its row is `active` and the rest are not. The layout's `push-sync` meta tag names the current user, and when that changes `push_sync.ts` posts the endpoint to `PushSubscriptionsController#sync`, which turns that user's row on and everyone else's off (`PushSubscription.sync`). `User#notify(title:, body:, path:)` queues a `PushNotificationJob` per active subscription, and `#deliver` deletes every user's row for the endpoint when the push service says it has expired. `.enabled?` while the service worker is on and the VAPID keys are set. Production-only user data, removed with its user. Nothing in the app sends a notification yet.
- `SourceReader` - A user an admin has let read a source whatever its license (`source.readers`), unique on `[source_id, user_id]`. Production-only user data: not in the compendium snapshot, and removed with its source or user.
- `ReadingPlace` - Where a user left off reading a source (`user.reading_places`): the sentence (`snippet_sentence`) and `token_index` the Read-tab page they last opened starts at, unique on `[user_id, source_id]`. Production-only user data like `SourceReader`, removed with its user, source or sentence.
- `SnippetSentence` - One sentence of a source (`belongs_to :source`, always): a line of a snippet's body, a snippet's heading, or the source's title or author, its **front matter**, which belong to no snippet. `role` says which (`title` / `author` / `heading` / `body`; `#title?`, `#author?`, `#heading?`, `#front_matter?`), and a check constraint keeps `snippet_id` empty exactly for front matter. Positions run from 0 within a snippet (heading first), unique on `[snippet_id, position]` by a constraint deferred to the end of the transaction, so a push can shift them; front matter is unique on `[source_id, position]`. `tokens` (jsonb) holds the pieces it was cut into, in order: each token's `text` as written (traditional stays traditional) and, for a word, the `sense_id` it is studied as; punctuation and other non-words carry no `sense_id`, nor does a word the segmenter skipped, which keeps why as `skip` (a Portuguese text's names English leaves as they are, people's or places', `"name"`, and other names and titles left in another language, `"foreign"`, and Roman numerals, `"numeral"`; in a Filipino text, also English in its English spelling, `"foreign"`, and emoticons with letters in them, `"emoticon"`). `#status` is `:new` with no tokens, `:finished` once every Han token has a `sense_id` and no token carries other keys, and `:in_progress` between. `tokens` has a GIN index (`jsonb_path_ops`), so finding the sentences that use a sense (`.pointing_at`, `StarredWords`) is quick.
- `Star` - A word a user wants to look into later (`user.stars`): a `headword` in a `language`, unique on `[user_id, language, headword]`. Keyed by the headword's text rather than an entry, so it covers every reading of the word and outlives compendium edits. Production-only user data like `ReadingPlace`, removed with its user. `Components::StarButton` toggles it through `StarsController`: on a language deck's answer view in the card front's top left (`s`), and in each Read-tab popover's corner. Each star carries its headword (`data-star-headword`), and the controller answers with a Turbo Stream that replaces every star for the headword on the page (`StarButton.targets`, one selector per place), so the card and every popover agree without a reload (a star's form carries `data-turbo`, since Turbo Drive is off). Not in demo mode. A language's starred words have a page of their own, `/<section>/starred` (`StarredWordsController#show`, a language section the user can see; `/mandarin/starred`), linked from its reading map and, once the user has starred a word in it, from its rail's heading on the decks page. `StarredWords` gathers it: the user's stars in the language newest first, each headword's entries (every reading and article; a headword the compendium no longer has is left out), and up to `StarredWords::EXAMPLES` (3) sentences per sense from sources the user may read (`Source.readable_by`), oldest source first, in one query over the `tokens` GIN index. Each word shows its star, dictionary links (`Components::DictionaryLinks`: Wiktionary at the language's section, and MDBG for Mandarin), and each entry's term and reading with its glosses, each over its sentences as written with the word marked (`Components::ExampleSentence`).
- `Flag` - A learner's report that a word looks wrong (`user.flags`), with a required `note` (at most `Flag::NOTE_LENGTH`, 280), for review. From an answered card (`Flag.for_card`) it points at the card's whole `entry`, the note saying which meaning; from the Read tab (`Flag.for_token`) at the `sense` one word in one sentence was given, with its `snippet_sentence` and `token_index`. It copies the word as it was flagged (`language`, `term`, `reading`, and `gloss`: every gloss the card shows, or the sense's), since a fix may change or delete it; a card's flag also keeps the `answers` the answer view showed (jsonb: its `options`, the `correct` one, the one `chosen`, and from level 3 up what was `typed`, which the fuzzy-find form sends as `answer[typed]` and `Study::Result#typed` carries), sent as hidden fields of its form, so `Flag` caps them at `MOST_OPTIONS` of `ANSWER_LENGTH`; a push deleting the entry, sense or sentence only clears the link. One open flag per user on an entry from its card, and per word in a sentence from the Read tab (partial unique indexes); a resolved one (`resolved_at`, with its `resolution`, explaining what was done) leaves room for another. Production-only user data like `Star`, removed with its user, and not in the compendium snapshot, since a push would wipe flags made since the last pull. Not in demo mode. `Components::CardFlag` (beside the card's star) opens a native popover with `Components::FlagForm`, or once sent the note and Withdraw; `FlagsController` answers either by Turbo Stream swapping the card's flag. Each Read-tab popover has a `Components::LookupFlag`, a nested popover with its own form; since popovers are shared, clicking a word fills in its sentence and token (`flag_controller.ts`, `flag#place`), and a sent note comes back as a fresh form with thanks or why it wasn't taken. A language's flags have a page, `/<section>/flags` (`FlagsController#index`): open flags first, then resolved ones with their resolutions, newest first, each with its word, the sentence it was flagged in or the answers its card showed (the right one ✓, the one picked ✗, and what was typed), the note, and Withdraw while open. Linked from the reading map and, once the user has flagged a word in the language, from its rail's heading on the decks page.
- `Spelling` - Another way a text writes an entry's word, in lower case ("sya" for "siya"), unique on `[entry_id, text]` and deleted with its entry. In the compendium snapshot, so it syncs. Finish records one, and `Spelling.settled?` decides when one no longer needs a judge (see Respellings under Snippet Processing).
**`WordList` languages:** `LANGUAGES` (on `WordList`) maps every individual ISO 639-2 language to its display name, keyed by shortest available code per BCP 47 ("zh", not "zho"; "tlh" works). Nothing in the app creates a word list any more — the deck form has no Language option — so the validation guards what the seed account and catalog copies carry.

**Deck/Card STI subclasses** (deck class names match their UI representation — the future skill tabs within a language section). Both hierarchies have an abstract language intermediate:
- `LanguageDeck < Deck` / `LanguageCard < Card` — never instantiated. `LanguageDeck` delegates `name` and `language` to the word_list and holds `mandarin?` and `hanzi_chars` (font features). Its cards are grouped from the list's senses (`CardSenses`): one per entry in simplified, one per entry and traditional form in traditional (a sense with none counts as its headword), and a card's id is its sense ids joined with `-`. A card also holds its word's other senses that a curriculum list holds, after the list's own, so a learner who knows a word's common meaning finds it beside the text's; they are scored with the card, and in traditional each joins only the card spelled as it is; the card front shows the card's form, with the word its first membership names as `example_word` under it where the list gives one (which of a kanji's readings the card asks for: 生 over 先生), and overrides `cards_in_category` / `reading_pairs` to join through items. `LanguageCard` overrides the content readers to read its `item`, requires one, and records a miss as an item-side decoy rather than a `card_distractors` row. The base `Deck#mandarin?` is `false`.
- `ReadingDeck < LanguageDeck` / `ReadingCard < LanguageCard` — forward study: multiple-choice (or fuzzy-find) recognition.
- `BasicDeck < Deck` / `BasicCard < Card` — plain forward flashcards on flat cards.
- `MusicDeck < Deck` / `MusicCard < Card` — microphone-driven music study on flat cards. Each `MusicCard.back` is a **single** note matching `MusicCard::NOTE_REGEXP` (e.g. `C4`, `F#3`), enforced by `Decks::CreateMusic` at import rather than by a model validation; sequences are formed at study time by windowing (see Music Decks). `MusicDeck` defaults `distractor_pool` to `"none"`.

`BasicDeck` and `MusicDeck` answer `flat_cards?` true. `BasicDeck` alone is `replaceable?` (CSV re-import). Card classes mirror the deck classes one-to-one; each deck declares its card class via `card_type` (no base-class default). Behavior lives on the two abstract intermediates; `ReadingCard`, `BasicCard`, and `MusicCard` exist for naming symmetry. In specs there is no `:card` factory — create cards through `:basic_card` / `:reading_card` / `:music_card`, and note that the `:deck` factory builds a `BasicDeck`.

**STI convention — `model_name` override:** each direct subclass of `Deck` / `Card` overrides `self.model_name` to return the parent's, so `form_with(model: reading_deck)` keeps routing to `decks_path` (not `reading_decks_path`). `LanguageDeck` and `LanguageCard` carry it for their own subclasses, which inherit it. Apply this to any new STI subclass of the base.

**`belongs_to` is optional by default** (`config.active_record.belongs_to_required_by_default = false`), so required associations are stated explicitly. `Deck` and `Card` use validations — `validates :deck_id, presence: true` on `Card`, `validates :item, presence: true` on `LanguageCard`, and the `word_list` presence/absence pair on `Deck` — backed by NOT NULL columns where the requirement is absolute.

**Card Progress (levels):**
- A card's **level** is its `correct_streak` plus one; it is **finished** ("done") at a streak of `Deck::LEVELS` (4), and leaves study until it is restudied from the Read tab (`Deck#finish_streak`, which `MusicDeck` overrides to its `round`)
- A right answer moves the card up a level, then the card waits before it is asked again (see Study Algorithm); a wrong answer resets `correct_streak` to 0, back to level 1
- A language sense's streak stops at `LEVELS` (`LanguageCard::CORRECT`), so overlapping lists can't stack it; a streak already past it, from before levels, stays and counts as finished
- Language and Basic decks don't advance `deck.round`; only Music decks have rounds
- The `Card` model's `.done(streak)` and `.not_done(streak)` scopes take the finish streak
- **Mark Complete** on the deck page (`DeckCompletionsController#create` → `Decks::Complete`, behind a confirm, in a box above Reset Progress while a card is unfinished) finishes every card at once: a streak of at least `LEVELS`, and a card never viewed counts as viewed, so it reads as finished rather than new. On a language deck it writes the owner's reading `SkillScore` for every sense in the list, so the words are finished in every deck and on every Read tab that holds them. Today's count, `last_correct_at` and the goal are left alone. Music decks finish by rounds, so they can't be completed (`Deck#completable?`)
- **Reset Progress** (`DeckResetsController#create` → `Decks::Reset`, behind a confirm, in a box above Delete on any deck with cards) sends every card back to new: a flat card's counters zeroed and `last_correct_at` cleared, a music deck back to round 1, and on a language deck the owner's reading `SkillScore`s on the list's senses deleted, so the words are new in every deck and on every Read tab. Remembered wrong answers, study days and the Read tab's place stay

### Keyboard Hotkeys

The app uses a **Stimulus hotkeys controller** (`app/javascript/controllers/hotkeys_controller.ts`) for keyboard shortcuts. It listens for `keydown` events at the document level and clicks the matching target element. It skips a target behind an open dialog or inside a `display: none` ancestor (such as the study frame while the Read tab is showing); a target that is hidden itself still works, which the study page's space-claiming span relies on. Keys typed into a text field are ignored (except `Ctrl` combos and `Esc`), but a focused radio or checkbox doesn't block hotkeys. The `[` / `]` text-size spans sit on the study page outside the frame, so they work on the Read tab. The `←` / `→` page links sit inside the Read tab's text, so they work only while it shows.

**Adding a hotkey to any element:**
```ruby
data = { hotkeys_target: "click", hotkey: "a" }
link_to("My Link", some_path, data:)
```

**Current shortcuts:**
- `1`-`5` - Select answer during study (`1` moves on from a new word's introduction)
- `Space` - Next card after answering; Next Deck / Reset All Goals on the milestone
- `Esc` - I don't know on a typed-answer card; Done for Now on the milestone
- `k` - Keep Going on the milestone (starts a new batch on the same deck; demo too); Keep Practicing on the come-back-tomorrow note
- `[` / `]` - Decrease / increase study text size (the Text size menu beside the Study | Read tabs)
- `←` / `→` - Turn the Read tab's page back / on
- `e` - Open the edit-card dialog during study
- `s` - Star / unstar the word after answering (language decks)
- `Ctrl+Enter` - Save the edit-card dialog
- `+` / `-` - Zoom the reading map in / out
- `c` - Recenter the reading map

**Hint styles:**
- `.hotkey-hint` - Prominent hint (amber background, bordered, used on buttons like "Press Space")
- `.keyboard-hint` - Subtle hint (muted text, used below answer grid for "Press 1-4 to answer")

### Payment Processing

Uses **Creem** (creem.io) for subscription payments:
- $5/month subscription
- Currently no extra features - just support for the project
- Webhook integration for subscription events
- Transparent messaging to users about what they're supporting

### Background Jobs

Jobs run on **Solid Queue**, with its tables in the main database:
- **Worker**: `bin/jobs` runs as its own `worker` process (`Procfile` and `Procfile.dev`). Without it, jobs queue up and never run.
- **Config**: `config/queue.yml` (dispatcher + workers; `JOB_CONCURRENCY` sets the worker process count) and `config/recurring.yml` (production-only schedule).
- **Recurring tasks**: hourly clearing of finished jobs (kept 14 days), and hourly `Demo::CleanupGuestUsers` via `CallableJob`. Schedule a new action the same way — `class: CallableJob` with the action name as the arg — rather than writing a job class per action.
- **Dashboard**: Mission Control is mounted at `/jobs` behind `AdminConstraint`, so it returns 404 for anyone but admins. Its HTTP basic auth is turned off for that reason.
- **Tests** use the `:test` adapter, so specs never touch the queue tables.

### Action Cable

Action Cable runs on **Solid Cable**, with its `solid_cable_messages` table in the main database:
- **Config**: `config/cable.yml` — development and production share the `solid_cable` adapter (polls every 0.1s, keeps messages 1 day). Development uses it too, rather than `async`, so a broadcast from the `worker` process reaches the browser.
- **Trimming**: old messages are cleared by a job, so it relies on the `worker` process running.
- **Tests** use the `test` adapter.
- Nothing subscribes yet, and `ApplicationCable::Connection` does no authentication — add it before streaming anything user-specific.

### Deploys

Heroku's build runs `assets:precompile`, which `lib/tasks/deploy.rake` follows, in production only (`config.x.build.migrate`), with `db:migrate` and `db:schema:cache:dump`:
- **Migrations run on every deploy**, during the build, while the old code still serves, so a migration must work with the code before it (strong_migrations helps).
- **The schema cache** (`db/schema_cache.yml`, git-ignored) goes into the slug, so a booting process reads its tables' columns from the file instead of querying for each. Rails ignores it if its version doesn't match the database's.

## Important Conventions

### File Organization

```
app/
├── actions/                      # Service objects (`.call` → Result); see Actions below
│   ├── backbones/
│   │   ├── check.rb              # A backbone text's words above its level, by base form (see Graded Backbones)
│   │   ├── check_report.rb       # Check's findings for a backbone's texts as lines to print (through `call[…]`)
│   │   ├── coverage.rb           # How much of a level's word list each version uses, what each loses against the one above, and by category (through `call[…]`)
│   │   ├── draft.rb              # Opus writes (or revises with feedback) one chapter at one level from the level above
│   │   ├── load.rb               # A source per version and a snippet per written chapter, in reading order (through `call[…]`)
│   │   ├── review.rb             # A fresh Opus reviewer's PASS / REWORK and problems for a draft
│   │   ├── resume.rb             # Carries on with a stopped draft: the loop again from it (its last REWORK applied unless fixed), saved like Run's (through `call[…]`)
│   │   ├── run.rb                # Writes a backbone's missing texts in order (through `call[…]`), keeping stopped drafts
│   │   ├── vocabulary.rb         # The original's most-used base forms above a level (through `call[…]`): list gaps and story words to settle before writing
│   │   └── write.rb              # One text's loop: draft, revise until within the level, review, apply, stop on trouble
│   ├── catalog/
│   │   └── copy_deck.rb          # Duplicates a public deck into a user's account
│   ├── compendium.rb             # Lookup / edit / sync namespace: TABLES (parents first), column helpers, Refused
│   ├── compendium/
│   │   ├── apply.rb              # Snapshot → database: add / update / delete by id, with a Report
│   │   ├── baseline.rb           # What the last pull or push left: the checksum and the columns it covers
│   │   ├── cast.rb               # A source's narrator and characters with their genders, built finished snippet by snippet (Sonnet)
│   │   ├── confirm.rb            # Opus keeps or drops each suggestion Flag made
│   │   ├── briefing.rb           # Prompt for reviewing entries: grouped by headword, each sense's lists and sampled snippet uses
│   │   ├── edit.rb               # Sense edits: add / revise / remove / attach / detach (Refused)
│   │   ├── export.rb             # Database → snapshot (COPY TO STDOUT)
│   │   ├── flag.rb               # Sonnet suggests fixes for a briefed batch of entries
│   │   ├── load.rb               # Snapshot → empty database (Apply, then advance id sequences)
│   │   ├── lookup.rb             # `rails compendium:lookup Q=…`: entries for a headword or gloss
│   │   ├── pull.rb               # `unpushed?` check before a pull resets the database
│   │   ├── production.rb         # A connection to production's database, its URL fetched from `heroku` each run
│   │   ├── push.rb               # Push guards, then Apply to production
│   │   ├── refine.rb             # `rails compendium:refine`: batches longest unreviewed first, writes kept suggestions, marks reviewed
│   │   ├── refine_prompts.rb     # The refiner's system prompts, plus a language's lexicon: how it stores words, its own rules and categories
│   │   ├── snapshot.rb           # One CSV per table; checksum / empty?
│   │   ├── suggestions.rb        # The refiner's suggestion files: apply / dismiss one, list the stale
│   │   └── staging.rb            # Loads a table's CSV into a temp table for Apply
│   ├── flags.rb                  # Learners' flags reviewed locally: `Flags::DIR` (tmp/flags)
│   ├── flags/
│   │   ├── fetch.rb              # Production's open flags → a file per language, keeping resolutions already written (through `call[…]`)
│   │   ├── resolve.rb            # A file's flags with a resolution → resolved in production, then out of the file (through `call[…]`)
│   │   └── sheet.rb              # A fetched file: flagged words, each with its flags and their resolutions
│   ├── creem/
│   │   ├── cancel_subscription.rb
│   │   ├── client.rb             # Creem HTTP client
│   │   └── create_checkout.rb    # Creates a Creem checkout session
│   ├── reading_map/
│   │   ├── angles.rb             # Gives each list that isn't a level list its `angle`: public lists by `Layout`, private ones beside the public lists they share the most words with (through `call[…]`)
│   │   ├── layout.rb             # Public lists' angles from their links: strongly linked lists share one, the biggest group up the center, the rest to either side by how close they are to it
│   │   ├── levels.rb             # Gives each word list with no `level` its band: the lowest level whose lists hold 80% of its words (through `call[…]`)
│   │   ├── links.rb              # Works out a language's `WordListLink`s: each public list joined to the three lists on its band or further out it shares the most less-common words with (through `call[…]`)
│   │   └── list_words.rb         # A list's words as a level list may hold them: names left out, base forms added where `Lemmas` knows the language
│   ├── sources/
│   │   ├── create.rb             # Saves a source + its front matter + the word_list named after it
│   │   └── grant.rb              # Lets a user (by username) read a source + gives them a deck over it
│   ├── snippets/
│   │   ├── attach.rb             # Appends a snippet's senses to its word_list, in snippet order
│   │   ├── briefing.rb           # Prompt for a list of occurrences: each sentence and word once, occurrences point at them
│   │   ├── categorize.rb         # Files memberships under a part of speech (Sonnet, headword + reading + gloss)
│   │   ├── create.rb             # Saves a snippet + its sentences (its heading first) as a section of a source
│   │   ├── curriculum_phrases.rb # The curriculum phrases a text writes in a language written with spaces, a word matched as listed or by its base form (levou em conta)
│   │   ├── curriculum_report.rb  # The report's Curriculum words cut lines: a curriculum word a sentence writes that a run of tokens cuts
│   │   ├── curriculum_words.rb   # The curriculum (`curriculum` lists) words a text writes, for the segmenter's prompt and the report (`CurriculumWords.for(language)`; `CurriculumPhrases` in a language written with spaces)
│   │   ├── cut_report.rb         # The report's Cut differently lines: a word the source keeps whole in one sentence and cuts in another, the rarer form's sentences named
│   │   ├── filipino.rb           # Filipino's prompts (`Snippets::Filipino::PROMPTS`): words kept in their form, accents and affixes included, no readings, markers glossed by their job
│   │   ├── finish.rb             # Closes a reviewed snippet: strip working keys, attach, categorize
│   │   ├── judge.rb              # Opus accepts or rejects proposed new senses
│   │   ├── japanese.rb           # Japanese's prompts (`Snippets::Japanese::PROMPTS`): words kept as written (a verb with all its endings, a helping verb after a te-form apart) with a kana reading, romaji readings, glosses for the form ("ate (polite)"), the lists' categories; `READING_FITS` checks the kana
│   │   ├── mandarin.rb           # Mandarin's prompts (`Snippets::Mandarin::PROMPTS`) for each step, and its categories
│   │   ├── mandarin/
│   │   │   └── policy.rb         # Card rules shared by Mandarin's prompts (segmentation, reading, function words)
│   │   ├── occurrence.rb         # One word token: its headword, traditional form and the compendium's senses for it
│   │   ├── portuguese.rb         # Portuguese's prompts (`Snippets::Portuguese::PROMPTS`): words kept in their form, no readings
│   │   ├── process.rb            # `rails snippets:process`: segments, then resolves, unprocessed sentences in batches, then glosses each resolved chapter's pronouns
│   │   ├── prompts.rb            # A language's system prompts per step (`Language#prompts`)
│   │   ├── pronouns.rb           # A language's third-person pronouns and each job's glosses by referent (`Language#pronouns`; Filipino's in `Snippets::Filipino::PRONOUNS`)
│   │   ├── proposal.rb           # A proposer's decision for one occurrence (existing / new / missegmented)
│   │   ├── propose.rb            # Sonnet decides each occurrence
│   │   ├── record.rb             # Turns a standing proposal into a token outcome; creates entry/sense
│   │   ├── referent_briefing.rb  # Prompt for whom a chapter's pronouns refer to: its sentences, each pronoun marked with its job's gloss, and the chapters before it for Opus
│   │   ├── referents.rb          # Glosses a resolved chapter's pronouns by whom they refer to (Sonnet, then Opus for the unclear); still unclear ones are left unresolved
│   │   ├── record_script_readings.rb # Finish's step: gives a word's entry the kana reading the segmenter found, where it has none
│   │   ├── record_spellings.rb   # Finish's step: remembers a reviewed snippet's respellings
│   │   ├── recut.rb              # A re-segmented sentence's tokens, unchanged ones keeping their sense
│   │   ├── report.rb             # `rails snippets:review`: a snippet token by token, plus unused senses
│   │   ├── respelled_report.rb   # The report's Respelled lines: unsettled spellings, once each, with counts
│   │   ├── review.rb             # Token edits: repoint / add_sense / resegment
│   │   ├── resolve.rb            # Escalation ladder (RUNGS) over a sentence batch, in slices; re-segments missegmented sentences once
│   │   ├── skipped_report.rb     # The report's Skipped lines: each skipped word once, with reason, count and first place
│   │   ├── segment.rb            # Sonnet segmentation, checked by the Han-rejoin test, with fallbacks
│   │   ├── spanish.rb            # Spanish's prompts (`Snippets::Spanish::PROMPTS`): words kept in their form, no readings, nouns with el / la / los / las
│   │   ├── spell.rb              # Finish's first step: a traditional text's spellings onto its senses
│   │   └── split_sentences.rb    # Body → sentences on Chinese terminal punctuation
│   ├── word_lists/
│   │   └── projection.rb         # Builds/replaces/edits items+pairings+cards from content rows
│   ├── decks/
│   │   ├── cards_csv.rb          # Shared CSV parsing/validation for all three create actions
│   │   ├── complete.rb           # Mark Complete: every card finished (a language deck's senses, so across decks)
│   │   ├── create_basic.rb       # Basic deck CSV import → flat cards
│   │   ├── create_music.rb       # Music deck CSV import (one note per card) → flat cards
│   │   ├── csv_examples.rb       # Optional example_front/example_back columns
│   │   ├── csv_reading.rb        # Optional `reading` column
│   │   ├── flat_cards.rb         # Card writer for Basic/Music: content lives on card columns
│   │   ├── replace.rb            # Re-import: diff CSV vs deck (add/remove/reset/keep)
│   │   ├── reset.rb              # Reset Progress: every card back to new (a language deck's senses, so across decks), a music deck to round 1
│   │   └── result.rb             # Shared Result object for the deck actions
│   ├── demo/
│   │   ├── cleanup_guest_users.rb # Removes expired demo guest users
│   │   └── create_guest_user.rb   # Creates a temporary guest user for the demo
│   ├── lemmas.rb                 # Base forms of a text's words (Sonnet), kept per form in tmp/lemmas/<language>.json (`Lemmas.in(code)`), for the backbone check, curriculum phrases and reading-map levels, in `Lemmas::LANGUAGES` (Mandarin, Portuguese, Filipino, Spanish and Japanese)
│   ├── lemmas/
│   │   ├── prompts.rb            # What a base form is in each language Lemmas can answer for (`Lemmas::Prompts::BY_LANGUAGE`)
│   │   └── prompts/
│   │       ├── mandarin.rb       # Mandarin's (`Lemmas::Prompts::Mandarin::PROMPT`): the word itself, or its parts where the lists hold them apart (跑出来 → 跑, 出来)
│   │       └── spanish.rb        # Spanish's (`Lemmas::Prompts::Spanish::PROMPT`): contractions and joined pronouns in parts, old forms as today's, and a reflexive verb as an alternative (se levantó → levantarse)
│   ├── segments.rb               # A text written without spaces as the segmenter cuts it, each sentence kept in tmp/segments/<language>.json (`Segments.in(code)`), for the backbone check
│   ├── llm.rb                    # Model ids, Llm::Error, `Llm.client` (set per environment)
│   └── llm/
│       ├── ask_each.rb           # Ask about a list; answer rows keyed by item index
│       ├── claude_cli.rb         # Development client: `claude -p` on the developer's subscription
│       └── fake.rb               # Spec client: queued answers / responder block, records calls
├── components/                   # Phlex view components
│   ├── account_menu.rb           # Header username and its popover: Account, Subscription, switch to another account signed in on the device, Add Account, Log Out (All)
│   ├── base.rb                   # Base component (supporter_badge / music_badge / texts_badge / catalog_badge / translation / with_translation)
│   ├── card_flag.rb              # The answered card's flag beside its star: a popover with a note to send, or the sent note and Withdraw
│   ├── card_front.rb             # Study card-front box; renders the reading gloss inside it
│   ├── card_preview.rb           # 5-card preview block (shared by catalog and share preview)
│   ├── map_controls.rb           # The reading map's Zoom out / Zoom in / Recenter buttons and their hotkeys
│   ├── map_drawing.rb            # The reading map's SVG: ring lines and the lines between nodes
│   ├── map_popover.rb            # A chip's or node's popover: name, known and new words, where it leads, Start or Continue
│   ├── map_chart.rb              # A language's reading map: rings as a list of chip and node buttons placed by CSS, over a drawing of the ring lines and links
│   ├── guide_card.rb             # Still, unclickable study card for the guide page (front, choices or typed answer)
│   ├── guide_example.rb          # Captioned figure around a guide picture
│   ├── guide_goals.rb            # Guide #goals section: the four goal modes, milestone buttons
│   ├── guide_reading.rb          # Guide #reading section: sample Read-tab words in each state, stars and flags, turning pages
│   ├── guide_levels.rb           # Guide #levels section: one card (花) through levels 1–4
│   ├── guide_level_notes.rb      # Notes under the levels: daily order, waits and Keep Practicing, typing and I don't know, readings, the level bar
│   ├── card_reading.rb           # Pronunciation/pinyin gloss (rendered inside CardFront on reveal)
│   ├── catalog_rail_card.rb      # A catalog rail card: a public deck, or a listed source through its preview deck
│   ├── catalog_toggle_button.rb  # Add / remove a deck or source to the catalog, given its listing path
│   ├── come_back_later.rb        # Study page note when every card left to finish is waiting, with the day the next is due
│   ├── deck_rail.rb              # A `DeckSection` as a heading (linking to its `#anchor`, e.g. `/catalog#mandarin`) over a sideways-scrolling rail (`rail` controller); the block fills it with cards (decks page + catalog)
│   ├── dictionary_links.rb       # A headword's links to look it up elsewhere: Wiktionary at its language's section, MDBG for Mandarin
│   ├── example_sentence.rb       # A sentence as written with one sense's words marked, over its text's title (starred words and flags pages)
│   ├── flag_form.rb              # A flag's note and Send, with hidden fields naming the word (and a card's answers), and after sending a message
│   ├── deck_texts.rb             # "Source" block under the card preview (catalog + share preview): title / author / license, marked not included when unshareable
│   ├── demo_banner.rb            # Demo-mode banner: sign up, the guide, and on a language deck its reading map
│   ├── error_explanation.rb      # Styled validation-error box
│   ├── fuzzy_find_answers.rb     # Typed-answer input for fuzzy-find mode (levels 3–4); extra hidden `fields` (reading `stage`, `practice`)
│   ├── goal_form.rb              # One study-goal form per goal mode (no goal / daily goal / target date / all due cards)
│   ├── round_progress.rb         # A music deck's round indicator (ROUNDS = 3)
│   ├── level_progress.rb         # A deck's words as one bar split by level (finished, levels 4–1, new) with "N% finished"
│   ├── deck_finished.rb          # Study page note once every card is finished: Next Deck / All Decks
│   ├── music_card_body.rb        # Mic-driven music study widget
│   ├── next_deck_link.rb         # Next Deck button (space hotkey), on the milestone and the come-back-tomorrow note
│   ├── practice_label.rb         # "Practice — streaks won't change" above the card while practicing
│   ├── music_csv_instructions.rb # CSV format help block for music decks
│   ├── replace_cards_dialog.rb   # Confirm dialog for re-importing a deck's cards
│   ├── section_rail.rb           # A `DeckSection`'s decks as a rail of cards: the featured deck, then every deck, heat on language cards
│   ├── section_selector.rb       # Links between section pages: each language the user can study, then Basic and Music
│   ├── session_milestone.rb      # Study milestone prompt (daily goal reached; Next Deck / Reset All Goals)
│   ├── session_progress.rb       # Study session progress bar
│   ├── study_answers.rb          # Study answer area per presentation mode (buttons / fuzzy find, reading stage)
│   ├── study_example.rb          # Optional example sentence on the answer view
│   ├── study_goal_dialog.rb      # Edit daily study-goal dialog
│   ├── study_level.rb            # "Level N" (· "Studying up to page N") above the card, the same before and after the answer
│   ├── reading_lookup.rb         # A Read-tab word's popover: its star, reading or article + gloss (+ Restudy once the word is done), or why a skipped word has no card
│   ├── reading_lookups.rb        # A Read-tab page's popovers, one per spelling of a word, and each word's star and flag
│   ├── lookup_flag.rb            # A Read-tab popover's flag: a nested popover with a `FlagForm` the clicked word fills in
│   ├── push_notification_toggle.rb # The account page's "Notifications on this device" checkbox (`push_notifications_controller.ts`), shown while `PushSubscription.enabled?`
│   ├── reading_word.rb           # A Read-tab word's button with its reading over it (Japanese: kana over each run of kanji, `Furigana`): opens its popover, records a view, tells the flag which word it is
│   ├── snippet_reading.rb        # Read tab text, one `ReadingPages` page in the `reading` frame: the source's credit on the first page, then the page word by word, each marked by its reading SkillScore (new / missed / done); lookup popovers (Restudy once a word is done)
│   ├── reading_page_links.rb     # A Read-tab page's Back / Next links (arrow-key hotkeys) around "Page N of M"
│   ├── script_options.rb         # The Characters menu's choices: Simplified / Traditional, saved to the deck
│   ├── star_button.rb            # A word's star, on the answered card (top left, `s`), in a Read-tab popover or on the starred words page: star / unstar its headword
│   ├── source_credit.rb          # A source's link (when it has one) · its license
│   ├── source_description.rb     # A source's description, when it has one
│   ├── source_license.rb         # A source's license name, linked to its terms when it has them
│   ├── study_menu.rb             # One study setting: a button showing what is picked, opening its menu of choices
│   ├── study_settings.rb         # The study page's settings beside the Study | Read tabs: text size, and on Mandarin decks font and characters, each a `StudyMenu`
│   ├── study_tabs.rb             # Study | Read radios (CSS `:has()` toggles study frame vs. text); the tab to switch to gets a marching stripe (`tab_nudge_controller.ts`)
│   ├── table.rb                  # `.table` pattern; block fills each row via `table.cell`
│   ├── target_goal_fields.rb     # Target-date fields (whole deck or up to a chapter, and the date) + today's goal and Recalculate
│   ├── target_prompt.rb          # Missed / reached target-date note under the progress bar
│   ├── text_csv_instructions.rb  # CSV format help block for text decks
│   ├── unknown_answer_button.rb  # A typed-answer card's "I don't know" (`Esc`): sends the form with nothing picked
│   └── word_states.rb            # An answered card's words as they now stand, for the Read tab (`word_states_controller.ts`)
├── domain/
│   ├── backbone.rb               # A graded backbone's config: levels (code, list, strict, guidelines), story and title words, chapters, headings, text paths, each version's source attributes
│   ├── card_senses.rb            # The senses a word list's cards are made of: the list's own, then their words' other senses a curriculum list holds (`CardSenses.sql` / `.for` / `.join` / `.holding` / `.senses`), read by study, progress, heat, the map's gains, Mark Complete and Reset Progress so they agree on what a card holds
│   ├── chapter_heading.rb        # A backbone chapter's snippet heading: Roman numeral and title, or kanji number and title (or the number alone); a chapter split into parts (`IX.2`) adds its part (九の二); one whose key is no numeral (a prologue) has its title alone
│   ├── deck_section.rb           # A section of a set of decks (a user's, or the catalog's): one per language A–Z, then Basic, then Music; `first_unmet` is its pick for Next Deck (a language's follows its reading map); `card_count` (the heading's count) counts its decks and listed sources
│   ├── furigana.rb               # A Japanese word cut for furigana: each run of kanji with its reading, found by matching the word's kana in its `script_reading`; also the segmenter's kana check
│   ├── heat.rb                   # How much of a word list a learner knows: `Heat.for(user, word_list_ids)` gives each list's entries, the share known (an entry's weakest reading streak, up to `Deck::LEVELS`) and its `new_words`, from one query; `Heat.of(deck)` works the same out from a deck's `with_progress` counts (the decks page)
│   ├── language.rb               # What processing a snippet needs per language: sentence ends, word characters, the segmenter's forms and their checks (`Language::Form`), its lexicon, skip reasons, whether words are spaced, pronouns glossed by referent, prompts (`Language::MANDARIN`, `Language::PORTUGUESE`, `Language::FILIPINO`, `Language::SPANISH`, `Language::JAPANESE`)
│   ├── language/
│   │   └── form_checks.rb        # The checks a segmenter's form must pass: same length (Mandarin), as written (Portuguese, abbreviations written out), standard spelling (Filipino)
│   ├── lexicon.rb                # How a language's entries are stored, snippet language or not: readings or none, articles or none, traditional forms or none, readings shown in its own script or not (Japanese), list categories, refiner rules (`Lexicon::MANDARIN`, `PORTUGUESE`, `FILIPINO`, `GERMAN`, `SPANISH`, `ITALIAN`, `JAPANESE`; a plain one for any other)
│   ├── lexicon/
│   │   ├── german.rb             # German's list categories and refiner rules (Mandarin's, Portuguese's and Filipino's live with their prompts in `Snippets`)
│   │   ├── italian.rb            # Italian's, likewise
│   │   └── spanish.rb            # Spanish's refiner rules (its categories live with its prompts in `Snippets`)
│   ├── reading_map/
│   │   ├── chart.rb              # What a learner's map shows for a language: rings, chips, the nodes they can see (with heat), links, and where each is drawn
│   │   ├── gains.rb              # What studying one list gains a learner in another, for many pairs in one query
│   │   ├── lines.rb              # The links between a map's nodes, and where each node's lines lead
│   │   ├── node.rb               # A list on the map: ring, angle, heat and the learner's deck over it (`started?`, `unmet?`, `met?`)
│   │   ├── rings.rb              # A language's rings: one per level and one past the top; the ring a list sits on
│   │   ├── spacing.rb            # Moves a ring's nodes apart until each has room, the one nearest the center staying put
│   │   └── started.rb            # A learner's started lists in a language, each one's deck and whether it is short of today's goal, and which list and deck come next
│   ├── starred_words.rb          # A user's starred words in a language: each headword's entries, and a few sentences per sense from texts they may read
│   ├── study_place.rb            # How far into its text a deck's study has reached: the first page of the earliest word not yet seen (each word's first page cached per source)
│   ├── reading_pages.rb          # A deck's text cut into Read-tab pages: each snippet starts one, a page breaks before the word that takes it past `CHARACTERS` Han characters or `WORDS` words; found by any token on it
│   ├── study.rb                  # Study engine; `Study.for(deck:)` dispatches by deck type
│   └── music_study.rb            # MusicStudy < Study; windows cards into note sequences
├── helpers/
│   ├── application_helper.rb     # (empty)
│   └── css_helper.rb             # `button_class(*modifiers)` → `.button` class lists (mixed into Components::Base)
├── mailers/
│   └── application_mailer.rb
├── jobs/
│   ├── application_job.rb
│   ├── callable_job.rb           # Runs `SomeAction.call` async (e.g. demo guest-user cleanup)
│   └── push_notification_job.rb  # Sends one push notification to one `PushSubscription`
├── controllers/
│   ├── application_controller.rb
│   ├── accounts_controller.rb         # Account create / show / update / remove / destroy
│   ├── account_switches_controller.rb # Switch to another account signed in on this device
│   ├── cards_controller.rb            # Single-card edit / destroy (turbo streams; via ProjectsCards)
│   ├── catalog_controller.rb          # Public catalog browse / preview / copy / try (the demo)
│   ├── catalog_listings_controller.rb # Publish / unpublish a deck to the catalog
│   ├── catalog_sources_controller.rb  # A listed source's catalog preview / copy / try (the whole source)
│   ├── concerns/
│   │   ├── demo_session.rb            # Demo guest-session helpers
│   │   └── projects_cards.rb          # save_card/destroy_card → Decks::FlatCards (flat decks only)
│   ├── deck_completions_controller.rb # Mark Complete on the deck page (`Decks::Complete`; not music decks)
│   ├── deck_resets_controller.rb      # Reset Progress on the deck page (`Decks::Reset`)
│   ├── deck_scripts_controller.rb     # Sets a deck's script (simplified / traditional), back to its study page
│   ├── decks_controller.rb            # `#create` dispatches CreateMusic vs CreateBasic on :deck_type
│   ├── milestones_controller.rb       # Updates a deck's study goal
│   ├── misses_controller.rb           # Read-tab miss: a new word's first click, or Restudy on a done word
│   ├── pages_controller.rb            # guide / pricing / privacy / terms
│   ├── push_subscriptions_controller.rb # Saves / removes the current user's push subscription for this browser; `sync` leaves only their row active
│   ├── replacements_controller.rb     # Re-import a deck's cards (Decks::Replace)
│   ├── section_decks_controller.rb    # A section's page at /<section>/decks: a language's reading map (visitors and guests too), or a member's Basic or Music decks
│   ├── sessions_controller.rb         # Login / logout
│   ├── shares_controller.rb           # Owner toggle (via :deck_id) + public preview/copy/try (via :token)
│   ├── snippets_controller.rb         # Snippet new / create under a source (admin)
│   ├── source_listings_controller.rb  # List / unlist a source in the catalog (admin)
│   ├── source_readers_controller.rb   # Who may read a source whatever its license: list / grant / revoke (admin)
│   ├── source_decks_controller.rb     # "Study this list": find-or-create a ReadingDeck over a source's list (admin)
│   ├── sources_controller.rb          # Source index / show / new / create (admin)
│   ├── readings_controller.rb         # A Read-tab page in its frame (`/decks/:deck_id/reading?sentence=…&token=…`), saved as the reader's place
│   ├── starred_words_controller.rb    # A language's starred words page at /<section>/starred
│   ├── stars_controller.rb            # Star / unstar a headword, swapping every star for it on the page by Turbo Stream
│   ├── flags_controller.rb            # Flag a word (card or Read tab, by Turbo Stream), withdraw a flag, and a language's flags page at /<section>/flags
│   ├── studies_controller.rb          # Study show/update; dispatches text vs music views
│   ├── study_goal_resets_controller.rb # Reset today's count on all decks, go to the first deck
│   ├── subscriptions_controller.rb    # Creem subscription show / create / destroy
│   ├── word_list_decks_controller.rb  # Start a list from the reading map: find or create the user's deck over it; a visitor becomes a guest
│   ├── webhooks/
│   │   └── creem_controller.rb        # Creem webhook receiver
│   └── welcome_controller.rb          # Landing page
├── models/
│   ├── application_record.rb
│   ├── user.rb              # has_many :word_lists, :decks (direct); has_one :subscription
│   ├── word_list.rb          # Language content selection decks point at; LANGUAGES lookup
│   ├── word_list_link.rb     # A reading-map line between two word lists
│   ├── item.rb             # Neutral term (side/text + Front-side metadata); glosses/distractors
│   ├── pairing.rb          # Front item ↔ Back paired_item join
│   ├── item_distractor.rb  # Front item ↔ Back distractor_item join (language decoys)
│   ├── card_distractor.rb  # Card-owned decoy text (flat-card decoys)
│   ├── deck.rb             # STI base — user/word_list; flat_cards?/replaceable?
│   ├── language_deck.rb    # Abstract parent of the item-backed decks — mandarin?/hanzi_chars
│   ├── reading_deck.rb     # STI subclass — forward language study
│   ├── basic_deck.rb       # STI subclass — plain flashcards on flat cards; replaceable
│   ├── music_deck.rb       # STI subclass — flat cards; defaults distractor_pool to "none"
│   ├── card.rb             # STI base — owns content columns + progress counters + score handle
│   ├── language_card.rb    # Abstract parent of the item-backed cards — content read from item
│   ├── basic_card.rb       # STI subclass — overrides model_name only
│   ├── reading_card.rb     # STI subclass — no behavior of its own
│   ├── music_card.rb       # STI subclass — NOTE_REGEXP (single note)
│   ├── study_day.rb        # Per-deck, per-day completion count (current batch)
│   ├── push_subscription.rb # One user's notifications on one browser; active while theirs is the account in use
│   ├── subscription.rb
│   ├── snippet.rb          # Source text feeding a word_list
│   ├── source.rb           # Where a word_list's snippets come from; LICENSES
│   ├── source_listing.rb   # A source listed in the catalog (production-only)
│   ├── source_reader.rb    # A user let read a source whatever its license
│   ├── reading_place.rb    # Where a user left off reading a source
│   ├── spelling.rb         # Another way a text writes an entry's word
│   ├── star.rb             # A headword a user starred to look into later
│   ├── flag.rb             # A learner's note that a word looks wrong, with a copy of the word, for review
│   └── snippet_sentence.rb # Sentence + its tokens, each pointing at a sense
├── nulls/
│   └── null_user.rb          # Null-object User for logged-out / guest requests
├── views/                    # Phlex views (inherit from Views::Base)
│   ├── base.rb               # Base view class (wraps the application layout)
│   ├── layouts/
│   │   ├── application.rb
│   │   ├── mailer.html.erb
│   │   └── mailer.text.erb
│   ├── pwa/
│   │   ├── manifest.json.erb        # PWA manifest (served at /manifest)
│   │   └── service-worker.js.erb    # PWA service worker (served at /service-worker.js): sets the current asset paths, then loads app/javascript/service_worker.ts's build
│   ├── accounts/
│   │   ├── new.rb
│   │   ├── remove.rb         # Delete-account confirmation (Permanently Delete Account / Cancel)
│   │   └── show.rb
│   ├── cards/
│   │   └── edit_form.rb      # In-dialog card edit form (front / back / reading / category / example)
│   ├── catalog/
│   │   ├── index.rb          # Public decks in `DeckSection` rails, each name linking to its preview (mic badge for music decks, 📖 for decks with shareable texts); Try This Deck for visitors and guests
│   │   └── show.rb           # Deck preview + texts + copy action, or try + log in for visitors and guests (mic badge in header)
│   ├── decks/
│   │   ├── index.rb          # Decks in `DeckSection` rails (each language, Basic, Music; `Components::SectionRail`); each features the deck Next Deck would pick there (`DeckSection#first_unmet`), else its most recently studied. Each language card shows its list's heat ("62% known", `Heat`), a source's for the whole source
│   │   ├── new.rb            # Three-way deck-type radio + language select
│   │   ├── show.rb           # Header + meta (cards / a music deck's round / language / catalog), Study + share / catalog / replace actions, scrolling cards table, complete / reset / delete boxes
│   │   └── replacements/
│   │       └── new.rb        # Re-import (replace) a deck's cards form
│   ├── pages/
│   │   ├── guide.rb          # Public "How Flash Works": levels (one card through levels 1–4), goals, the Read tab; sections #levels / #goals / #reading
│   │   ├── pricing.rb
│   │   ├── privacy.rb
│   │   └── terms.rb
│   ├── section_decks/
│   │   ├── map.rb            # A language's page: the section selector over its reading map (`Components::MapChart`)
│   │   └── rail.rb           # The Basic or Music page: the selector, Create New Deck, and the user's decks of that kind as a rail
│   ├── sessions/
│   │   └── new.rb
│   ├── shares/
│   │   └── show.rb           # Public share-link preview (attributed to owner)
│   ├── studies/
│   │   ├── show.rb           # Text-deck study prompt (answers via StudyAnswers)
│   │   ├── update.rb         # Text-deck answer result (renders CardReading + StudyExample)
│   │   ├── music_show.rb     # Mic-driven music study prompt
│   │   ├── music_update.rb   # Music answer result
│   │   └── study_page_data.rb # Study-page data helper: text-size / font / wake-lock controllers around the frame and the Read tab
│   ├── snippets/
│   │   └── new.rb            # Heading (optional) / body, under a source
│   ├── source_readers/
│   │   └── index.rb          # A source's readers (Remove each) + add-by-username form
│   ├── sources/
│   │   ├── index.rb          # Admin's sources with their status; "Study this list" once one has a finished snippet
│   │   ├── new.rb            # Title / language / author / source URL / license
│   │   └── show.rb           # A source's credit and its snippets with their status; "Add a snippet", "Study this list", "Share" and the catalog toggle once a snippet is finished
│   ├── flags/
│   │   └── index.rb          # A language's flags: open first, then resolved with their resolutions; a card's flag with the answers it showed
│   ├── starred_words/
│   │   └── show.rb           # A language's starred words: each with its star, dictionary links, entries, glosses and example sentences
│   ├── subscriptions/
│   │   └── show.rb
│   └── welcome/
│       └── index.rb
├── javascript/
│   ├── application.ts
│   ├── channels/
│   │   └── consumer.ts
│   ├── helpers/
│   │   ├── assert.ts                 # `assert` / `ensure` runtime guard
│   │   ├── send_json.ts              # `sendJson`: sends JSON with the CSRF token, throwing when it fails
│   │   └── word_state.ts             # `setWordState`: a Read-tab word's new / missed / done class
│   ├── controllers/
│   │   ├── application.ts             # Stimulus application bootstrap
│   │   ├── index.ts                  # Controller manifest (register each controller here)
│   │   ├── auto_advance_controller.ts # Auto-advances to the next card after answering
│   │   ├── clipboard_controller.ts   # Copies an input value to the clipboard on click
│   │   ├── confirm_submit_controller.ts # Confirm-before-submit guard
│   │   ├── deck_type_controller.ts   # Toggles CSV instructions + language/music fieldsets on creation form
│   │   ├── dialog_controller.ts
│   │   ├── file_upload_controller.ts
│   │   ├── flag_controller.ts        # Read-tab word click fills its shared popover's flag form with the word's sentence and token
│   │   ├── fuzzy_find_controller.ts  # Typed-answer matching for fuzzy-find study mode
│   │   ├── hotkeys_controller.ts     # Document-level keyboard shortcuts
│   │   ├── miss_controller.ts        # Read-tab misses: a new word's first click (`view`) or Restudy (`restudy`); POSTs the sense, marks it missed
│   │   ├── mobile_nav_controller.ts
│   │   ├── music_study_controller.ts # Mic capture + RAF loop + sequence-state-machine glue
│   │   ├── music_study_helpers.ts    # Helpers for music_study_controller
│   │   ├── push_notifications_controller.ts # Turns push on / off for the current user, leaving the browser subscribed for others
│   │   ├── reading_map_controller.ts # Reading map: zoom steps that keep the middle steady, and scrolling to the starting node on load and on Recenter
│   │   ├── tab_nudge_controller.ts   # Stripes the Read tab while study's page (the level label's `data-page`) is past the Read tab's, and the Study tab while reading is past study's
│   │   ├── text_size_controller.ts   # Study text size from its menu (persists to localStorage)
│   │   ├── timezone_controller.ts    # Sets the browser time zone on a hidden field
│   │   └── word_states_controller.ts # Marks Read-tab words with the states an answer sent
│   ├── music/                        # Pure, framework-free audio modules (100% Vitest coverage)
│   │   ├── note_utils.ts             # Note ↔ frequency, sequence parsing
│   │   ├── pitch_detector.ts         # YIN-style pitch detection from Float32Array samples
│   │   ├── reference_player.ts       # Web Audio sine playback for note sequences
│   │   └── sequence_session.ts       # Pure state machine: hold-to-classify, advance/reset/complete
│   ├── pwa/
│   │   ├── notifications.ts          # The service worker's push notifications: shows them, and opens (or focuses) their page on click
│   │   ├── push_sync.ts              # Tells the server when the account in use on this browser changes
│   │   ├── register.ts               # Registers the service worker when the layout renders its meta tag
│   │   └── worker.ts                 # The service worker: caches current assets as used, drops stale ones, offline page for failed page loads
│   └── service_worker.ts             # Service worker entry point (loaded by app/views/pwa/service-worker.js.erb)
└── assets/
    ├── pages/
    │   └── offline.html              # Shown by the service worker when a page fails to load (inline styles only)
    └── stylesheets/                  # See CSS Organization above
        ├── accent-box.css
        ├── application.css
        ├── auth.css
        ├── button.css
        ├── card.css
        ├── catalog.css
        ├── custom.css
        ├── decks.css
        ├── demo-banner.css
        ├── dialog.css
        ├── edit-card.css
        ├── flash.css
        ├── layout.css
        ├── music-study.css
        ├── price-display.css
        ├── pricing.css
        ├── reading-map.css
        ├── subscription.css
        ├── table.css
        └── welcome.css

drafts/                  # Git-ignored: content being written before it goes into the database
└── backbones/           # One folder per graded backbone (see Graded Backbones)

db/
├── seeds.rb             # Entry point (loads db/seeds/*)
└── seeds/
    ├── admin.rb         # Local admin (admin / password); development and test only
    └── music_decks.rb   # Seeds starter music decks, owned by the admin

lib/
├── route_constraints/
│   └── admin_constraint.rb  # Routes inside `constraints AdminConstraint.new` 404 for non-admins
└── tasks/
    ├── call.rake            # call[Name,arg,…]: calls an action with the args splatted, printing the lines it returns
    ├── compendium.rake      # compendium:pull / compendium:push / compendium:lookup / compendium:refine (see Compendium Sync, Compendium Refiner)
    ├── deploy.rake          # A production build migrates and dumps the schema cache after assets:precompile (see Deploys)
    └── snippets.rake        # snippets:process / snippets:review (see Snippet Processing)
```

### Actions

Business logic lives in **action modules** under `app/actions/`. Each action is a module with a `.call` class method that returns a `Result` object:

```ruby
module Catalog
  module CopyDeck
    def self.call(user:, deck:)
      # ... perform work ...
      Result.new(success: true, record: new_deck)
    end

    class Result
      attr_accessor :success, :record
      def initialize(success:, record:) = ...
      def success? = success
    end
  end
end
```

Controllers call actions and branch on `result.success?`.

### Remove Routes

`config/initializers/removable_resources.rb` adds a `remove` action to `resources` and `resource` routes, next to the standard ones (`GET /posts/:id/remove` → `posts#remove`, helper `remove_post_path`). It shows a confirmation page before `destroy`, the way `new` pairs with `create` and `edit` with `update`. It works with `only:` and `except:` like any other action, so a resource listed with `only:` gets it only when `:remove` is named. API-only resources don't get it. Account deletion uses it: the account page's "Delete Account" links to `Views::Accounts::Remove`, whose button sends the `DELETE`. The patch relies on private Rails routing code; `spec/routing/removable_resources_spec.rb` fails if a Rails upgrade breaks it.

### Card writers

**`Decks::FlatCards`** (`app/actions/decks/flat_cards.rb`) is the only card writer. It serves Basic and Music, whose cards own their content: rows become card columns plus `card_distractors` rows, with no indirection to reconcile. A "row" is a hash of the shape a CSV row or the edit form produces, `{ front:, back:, category:, distractors:, reading:, example_front:, example_back:, source_card_id? }`. Its entry points are `build` / `replace` / `project` / `remove_card` / `front_taken?`, and callers (`Decks::CreateBasic`, `Decks::CreateMusic`, `Decks::Replace`, the `ProjectsCards` concern, `Catalog::CopyDeck`) name it directly.

`replace` matches rows to existing cards by `front`, preserves the progress of any card whose `back` survives unchanged (a changed back zeroes the counters), and carries over `PRESERVED` fields (`reading`, `example_front`, `example_back`) when the CSV omits those columns.

There used to be a second writer behind a `Deck#card_writer` seam, because language decks wrote through `WordLists::Projection` instead. Language content is frozen now — no upload, edit, delete, or re-import — so the seam had one implementation and was removed.

**`WordLists::Projection`** (`app/actions/word_lists/projection.rb`) is what remains of the language write path. It creates nothing in the item graph; both entry points work over content that already exists:
- `build_cards(deck, limit:)` — one card per paired Front item in the deck's word_list. Runs when a deck is created over existing content, i.e. a catalog copy. Unpaired items (accreted decoys) get no card.
- `add_distractor(card, text)` — a wrong guess accretes the guessed text as an unpaired Back item + `ItemDistractor` (never spawns a card). The flat families write `card_distractors` from `Card#record_distractor` instead.

Sibling-deck reconciliation used to live here: forward and reverse decks shared a word list, so every content change had to propagate between them. Writing decks are gone and nothing reshapes an existing word_list's items, so that machinery went with them.

### Authentication

- Custom authentication (no Devise)
- `current_user` helper available in all views
- `current_user.logged_in?` to check authentication status
- Skip authentication on public pages with `skip_before_action :authenticate_user`
- **Account switcher**: several accounts can be signed in on one device (a family sharing a tablet). The session keeps `user_id` (the active account) and `user_ids` (every member signed in there; guests never join it). Logging in adds to the list, keeping the account already signed in. The header's username (`Components::AccountMenu`) opens a popover with Account, Subscription, the `other_accounts` to switch to (`AccountSwitchesController#create`, only to an id already on the list), Add Account (the login form), Log Out and, with others signed in, Log Out All (`DELETE /session` with `everyone`). Log Out takes off only the current account and switches to another on the list. Switching asks for no password

### Environment Configuration

Environment variables are managed through `.env` files:

- **`.env.local`** - Development environment variables (not committed to git)
- **`.env.test`** - Test environment variables (committed to git)
- **`.env.example`** - Template showing required variables (committed to git)

Common variables:
- `CREEM_API_KEY` - Creem payment API key
- `CREEM_WEBHOOK_SECRET` - Secret for validating Creem webhooks
- `COMPENDIUM_USERNAME` - Your production admin username; `compendium:push` gives new word lists to this user (`.env.local` only)
- `VAPID_PUBLIC_KEY` / `VAPID_PRIVATE_KEY` / `VAPID_SUBJECT` - Keys for sending push notifications (`.env.example` shows how to make them); without them push is off and the account page hides its toggle

**Important:** Never commit `.env.local` or any file containing real API keys.

### Testing

The project uses **RSpec** for automated testing with a comprehensive local testing skill:

- **Test Skill Location:** `.claude/skills/rspec-testing.md`
- **Running Tests:** `bundle exec rspec` or `RAILS_ENV=test bundle exec rspec`
- **Test Organization:** Tests live in `spec/` with subdirectories for models, requests, actions, etc.

**Key Testing Conventions:**
- No `let` blocks - use inline setup
- One assertion per test (avoid linter warnings)
- Use `change_record` matcher for database changes
- WebMock for HTTP requests (don't stub client classes)
- `Llm::Fake` for LLM calls: every example gets a fresh one as `Llm.client` (`llm` in specs); queue answers with `llm.answer(...)` / `llm.fail(...)`, or answer from the prompt with `llm.respond { |call| ... }`, and check `llm.calls`
- Environment variables in `.env.test` (don't stub in specs)
- Create focused, behavior-driven tests

See `.claude/skills/rspec-testing.md` for detailed guidelines and examples.

### JavaScript Testing

The project uses **Vitest** with **jsdom** for JavaScript/TypeScript tests:

- **Running Tests:** `pnpm vitest` (or `pnpm test` which also runs `tscheck` and `eslint`)
- **Config:** `vitest.config.ts`
- **Test Files:** `spec/javascript/**/*_spec.ts`
- **Stimulus Helper:** `spec/javascript/support/stimulus.ts` provides `bootStimulus()` and `getController()`

**Key Conventions:**
- Use `vitest` imports (`describe`, `expect`, `it`, `vi`) — not globals
- Follow the same one-assertion-per-test pattern as RSpec
- Use top-level `describe` blocks per method/behavior (not one nested `describe`)
- Keep describe arrow functions under 50 lines (split into multiple top-level describes)
- Use named helper functions for DOM setup, element lookups, and test data
- `DataTransfer` is not available in jsdom — use `Object.defineProperty` to set `files` on file inputs

**Coverage Thresholds (enforced):**
- 100% branch coverage
- 100% function coverage

**Linting:**
- `pnpm eslint` — strict max-len of 80 chars (`@stylistic`) / 84 chars (base), URLs excluded
- `pnpm stylelint` — for CSS files
- `pnpm tscheck` — TypeScript type checking with `--noEmit`

### Forms

**Use `form_with` for all forms:**
```ruby
form_with(model: deck, class: "deck-form") do |form|
  div(class: "form-field") do
    form.label(:name, "Deck Name", class: "form-label")
    form.text_field(:name, required: true, class: "form-input")
  end

  form.submit("Create Deck", class: "btn-submit")
end
```

### Error Handling

**Display errors with icon and styled container:**
```ruby
errors = deck.errors
if errors.any?
  div(class: "error-explanation") do
    div(class: "error-icon") { "⚠" }
    div(class: "error-content") do
      h2 { "#{pluralize(errors.count, "problem")}:" }
      ul do
        errors.full_messages.each do |message|
          li { message }
        end
      end
    end
  end
end
```

### Animations

**Use subtle, meaningful animations:**
- Fade in on page load
- Staggered animations for lists/grids
- Hover lifts with shadow changes
- Active state "press down" effect
- Respect `prefers-reduced-motion`

```css
@keyframes fadeInUp {
  from {
    opacity: 0;
    transform: translateY(20px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after {
    animation-duration: 0.01ms !important;
    transition-duration: 0.01ms !important;
  }
}
```

## Important Notes

### Deck Catalog

Users can browse and copy public decks at `/catalog`:
- **Browse**: `/catalog` — all public decks, grouped like the decks page into `DeckSection` rails (`Components::DeckRail`): each language A–Z, then Basic, then Music, each language's heading linking to its reading map (no auth required)
- **Card counts**: the rails count cards with the decks and sources query (`Deck.with_entry_counts`, `Source.with_entry_counts`, read by `#cards_count`): a language list's entries, without the owner's progress or the traditional script's extra cards
- **Preview**: `/catalog/:id` — card preview (first 5 cards), deck info, and the source the deck's words came from (`Components::DeckTexts`, also on the share-link preview, once a snippet is finished: the source's title, author, license and description, or "Not included — words only" when its license keeps it from sharing) (no auth required)
- **Texts badge**: a deck with a studyable snippet (`Snippet.studyable`) and a shareable source (`Deck#shares_texts?`, through `Source#studyable?`, which goldiloader loads for a whole rail at once without loading sentences) gets a 📖 on its catalog card
- **Copy**: `POST /catalog/:id/copy` — adds the deck to the current user's account (auth required). A **Basic or Music** deck is duplicated, cards and all. A **language** deck is added *by reference*: the new deck points at the source's `word_list`, and only its cards (the progress anchors) are new — the words themselves are canonical and shared. A copy of a deck over a source's list covers the whole source. A `Deck` validation blocks a second deck over the same word_list for one user, so adding twice errors instead of silently duplicating. A Basic or Music copy records the deck it came from in `source_deck_id`.
- **Already yours**: `User#deck_for(deck)` finds a member's own deck for a catalog or shared deck: the deck itself, a copy (`source_deck_id`), or, for a language deck, any deck over its word_list. The catalog marks such decks "✓ In your decks" (linking to study), and the catalog and share-link previews show "Study (in your decks)" in place of "Add to My Decks".
- **Try (the demo)**: `POST /catalog/:id/try` → `CatalogController#try` — logged-out visitors and guests get "Try This Deck" on the catalog cards and the preview. It always starts a fresh guest user (`Demo::CreateGuestUser`, capped at `Deck::GUEST_CARD_LIMIT` cards) over the deck and goes to its study page; a guest who tries another deck leaves the old one to the hourly cleanup. A guest who signs up becomes the account (`AccountsController#create`), keeping their decks and progress; one who logs in to an existing account is deleted. `/demo` redirects here.
- **Listed sources**: a source an admin lists from its page (`Components::CatalogToggleButton` → `SourceListingsController`, once a snippet is finished) shows in its language's rail among the public decks, by name, through `Source#preview_deck` (an unsaved `ReadingDeck` over its whole list, for its cards, count and texts). Its card (`Components::CatalogRailCard`, which renders every catalog card) and preview (`/catalog/sources/:id`, `CatalogSourcesController`, rendering `Views::Catalog::Show` with `source:`) work like a deck's, and **Add** and **Try** make a deck over the whole source (`User#reading_deck_over`; `Demo::CreateGuestUser` takes the source's `word_list:`).
- Deck visibility is controlled by `deck.visibility` (`"public"` / `"private"`)
- **Admins** publish/unpublish a deck to the catalog from the deck-show page (`Components::CatalogToggleButton` → `CatalogListingsController#create`/`#destroy`, which flips `visibility`). Non-admins have no visibility UI.

### Deck Sharing (revocable link)

Private decks can be shared with a friend via a revocable token. The `decks.share_token` column is nullable and uniquely indexed; presence = link active.
- **Generate / revoke**: owner POSTs to `/decks/:deck_id/share` (sets a fresh `urlsafe_base64(16)` token) or DELETEs to revoke. Both handled by `SharesController#create` / `#destroy`; backed by `Deck#generate_share_token!` / `#revoke_share_token!` / `#shared?` on the model.
- **Public preview**: `GET /shared/:token` → `SharesController#show` renders `Views::Shares::Show` with no auth (`skip_before_action :authenticate_user, only: [:show]`). Attributes the deck to its owner ("shared by [username]"). Returns 404 if the token doesn't match a current deck (revocation just nullifies the column).
- **Add to my decks**: `POST /shared/:token/copy` → `SharesController#copy` reuses `Catalog::CopyDeck` to fork the deck into `current_user`'s account.
- **Try without an account**: `POST /shared/:token/try` → `SharesController#try` spins up a guest user (`Demo::CreateGuestUser`) over the shared deck and redirects into a study session (no auth, like the catalog's Try).
- **Share UI on deck show page** uses a Stimulus `clipboard` controller for copy-to-clipboard on the share-link input.
- Sharing is orthogonal to `visibility` — a `"private"` deck can have a token without being listed in the catalog.

### CSV Import

Decks are created by uploading CSV files. The deck-creation form has a two-way "Deck Type" radio (Basic / Music), with a create action each: `Decks::CreateBasic` and `Decks::CreateMusic`. Both share `Decks::CardsCsv` for parsing and validation, and both land their rows on flat cards via `Decks::FlatCards.build`.

**Language decks are not creatable.** There is no Language option on the form, and anything that still submits `deck_type=language` (a stale form, a hand-rolled POST) falls through to Basic — a freeform front/back CSV is exactly what a Basic deck is for. Language decks arrive only from the catalog. `Decks::CreateLanguage` is gone; `WordLists::Projection.build` is now reached solely through `Catalog::CopyDeck`.

**Text decks (`Decks::CreateBasic`):**
- Required columns: `front`, `back`; optional: `category`, `distractors`, `reading`, `example_front`/`example_back`
- `front` must be unique within the file; multiple `back` answers separated by `;`
- Presence of a `distractors` column sets the deck's `distractor_pool` to `"preset"` (each row must then supply distractors); otherwise it's `"category"`
- `reading` populates the card's (or Front item's) `reading` — the pronunciation gloss shown on reveal; see Reading below

**Music decks (`Decks::CreateMusic`):** see Music Decks section below.

### Music Decks

Microphone-driven music study (target: guitar / ukulele). Public music decks appear in the catalog with a 🎤 badge (rendered via `Components::Base#music_badge`).

**Card data model:**
- `front` = label, **hidden during attempt**, revealed on success (e.g. `"E string, 3rd fret"`)
- `back` = a **single** note matching `MusicCard::NOTE_REGEXP` (`/\A[A-G]#?[1-8]\z/` — sharps only, octaves 1–8, e.g. `C4`, `F#3`), checked by `Decks::CreateMusic` at import
- Multi-note **sequences are formed at study time**, not stored per card — `MusicStudy` windows several cards together (see dispatch below).

**CSV format:** same headers as text decks (`front,back,category`), one note per `back`. The `ordered` flag on the deck (a checkbox on the new-deck form) controls whether study windows are drawn in file order.

**Domain dispatch:** `Study.for(deck:)` returns `MusicStudy` for music decks. `MusicStudy` overrides card selection to build a **window** of `deck.round` cards (consecutive from an anchor if `deck.ordered?`, else the anchor plus random others) and studies them as one note sequence. It answers the whole window (`answer_window`, permitting `card_ids: []`): the JS POSTs the played sequence and the expected value is the cards' `back`s joined with `,`. Progress is bumped per card in the window; the deck moves to the next round when no cards remain not-done — so higher rounds study longer sequences.

**Study UI:** `StudiesController#show`/`#update` dispatches to `Views::Studies::MusicShow`/`MusicUpdate` (vs `Show`/`Update`) when `deck.music?`. The MusicShow view renders `Components::MusicCardBody`, which is the mic-driven widget — Start Microphone gate, Play Reference button, hidden card front, progress counter, and a hidden form the JS POSTs through on completion. Music decks have **no study goal**: the music views show only the round indicator (no session progress bar, goal dialog, or milestone), so practice runs on without a stopping point. `decks.study_goal` still holds a value (NOT NULL) but is unused.

**JS modules** (under `app/javascript/music/`) — pure, framework-free, 100% Vitest coverage:
- `note_utils.ts` — `noteToFrequency("A4") → 440`, `frequencyToNote(440) → {note: "A4", cents: 0}`, `parseSequence("C4,E4,G4") → ["C4", "E4", "G4"]`. Equal-temperament from MIDI; sharps only, no flats.
- `pitch_detector.ts` — `detectPitch(samples, sampleRate, options?) → Hz | null`. Simplified YIN (cumulative-mean-normalized difference function + first-below-threshold + local-min walk). No parabolic interpolation — accuracy is sufficient for the ±50¢ tolerance, and skipping it keeps branch coverage tractable. Defaults: threshold 0.15, search range 60–2000 Hz.
- `reference_player.ts` — `playSequence(ctx, notes, options?) → Promise<void>`. Schedules each note as a sine fundamental + sine partial one octave up so low notes (e.g. guitar E2 = 82 Hz) stay audible on laptop speakers. Uses an injected `AudioContextLike` with **method shorthand** signatures so real DOM `AudioContext` is bivariantly compatible — see the file's eslint-disable comment for why this matters.
- `sequence_session.ts` — `step(state, input) → {state, event}`. Pure state machine that consumes one detected pitch per frame, holds candidate notes for `holdMs` ms before classifying. Tracks an `attemptCount`; when it reaches `notes.length` without completing the sequence, emits `needs_replay` and resets so the controller can re-play the reference. Events: `advanced` / `completed` / `reset` / `needs_replay` / `noop`.

**Stimulus controller:** `app/javascript/controllers/music_study_controller.ts` is the thin glue layer — `getUserMedia`, `AudioContext`, `AnalyserNode`, RAF loop, calling into `sequence_session.step` per frame, and `form.requestSubmit()` on completion. Spec mocks are in `spec/javascript/support/music_study_harness.ts`.

**Mic & audio constraints:**
- `getUserMedia` and `AudioContext` require HTTPS. Rails dev (`bin/dev`) defaults to plain HTTP — use a self-signed cert or staging to actually exercise the mic flow.
- `AudioContext` autoplay policy: create/resume inside a user-gesture handler. The controller honors this by gating creation behind the explicit "Start Microphone" button.

### Reading (pronunciation gloss)

Cards can carry an optional pronunciation/gloss (e.g. Mandarin pinyin) kept separate from `back`. Keeping it out of `back` keeps the multiple-choice options clean — the gloss is revealed with the card rather than baked into every answer string.
- **Data**: `cards.reading` for the flat families; `items.reading` on the Front item for language decks, which `LanguageCard` delegates through. Imported via an optional `reading` CSV column (`Decks::CsvReading`, wired through the create actions / `Decks::Replace` / `Catalog::CopyDeck`) and editable in the card edit form on flat decks (the card view is kept in sync by a `card-reading` turbo-stream replace from `CardsController`).
- **Display**: `Components::CardFront` takes an optional `reading:` and renders `Components::CardReading` *inside* the card-front box, directly under the character, so the two read as one unit. The answer (update) view passes `reading:`, and so does the question view when it re-renders after a passed reading stage (the confirmed reading stays visible while the translation is answered — see Study Algorithm). The initial pre-answer and music views omit it, so nothing shows before answering and the gloss never lands on the distractor options.
- **Study**: the reading also powers the **reading stage** from level 2 up — answer the reading, then the translation (see Study Algorithm). The box border/stripe/shadow live on `.card-front-wrapper` (not the `.card-front` `<h2>`) so the character and reading share one frame. There is no show/hide configuration; a deck that shouldn't show readings simply omits the `reading` column.

### Study Algorithm

The study engine (`app/domain/study.rb`) manages card selection and answer processing:
- **Waits**: after a right answer a card waits before it is asked again, by the streak the answer left (`Deck::WAITS`): a day after level 1, three days after level 2, a week after level 3, counted in calendar days in the user's time zone from `last_correct_at` (on a language deck, the latest among the senses at the entry's weakest streak, in any deck, so a card holding a sense never answered right is due whatever its other senses' answers). A card missed since a right answer waits out that answer's day. `Deck.due_before` is the SQL both kinds of deck share, and the study pool leaves waiting cards out (`Card.due` / `Card.waiting`, `LanguageDeck#study_pool`). When every card left to finish is waiting (`Deck#waiting?`), the study page shows `Components::ComeBackLater` with the day the next card is due (`Deck#next_due_on`, which tries the pool on each day ahead) and Next Deck, Keep Practicing and All Decks (Sign Up Free and Keep Practicing in demo mode). Music decks build their windows without the pool, so the rule doesn't touch them
- **Practice**: Keep Practicing opens the study page with `practice=true`, which `StudiesController` honours only while the deck is `waiting?` (so a stale link, or one used once a card is due, studies as usual). `Study.for(practice: true)` studies the not-done waiting cards instead (`study_pool(practice: true)`). A right answer writes nothing; a miss is a real one (streak reset, distractor recorded), so the card stays in practice until tomorrow. Every answer button, the fuzzy-find form, the reading-stage re-render and the Next Card link carry the flag, and `Study::Result#practice?` tells the answer view. `Components::PracticeLabel` ("Practice — streaks won't change") shows above the card
- **Batches**: the study pool (`Deck#study_pool`) orders the unfinished cards highest level first, each level in the deck's order (card order on flat decks, list order on language decks), and `Study#pick_next_card` takes the first `Study::WINDOW` (20) and keeps those at the top level, so a session works through level 4 cards, then level 3, and so on down to level 1 and new ones, and the format changes only between batches. Within the window, the first card never viewed (`view_count` 0; on a language deck the entry's lowest `skill_scores.view_count`) comes next while fewer than `Study::NEW_WORDS` (5) of the window's cards have been seen, so a learner has at most five new words in hand at once and a new one comes in as each is answered right; otherwise it picks a seen card at random. A "Level N" label (`.study-level`) shows above the card, and on a deck over a text it adds how far study has reached, "Studying up to page 15" (`StudyPlace`: the Read-tab page the earliest word the learner has not seen first appears on, since words seen in other decks would run ahead of the furthest seen one; once all are seen, the last page bringing in a word; each word's first page is worked out from `ReadingPages` and cached per source, keyed on its sentences' latest change and count and the page length, so a card costs one query for the learner's seen words)
- **Introduction**: a level-1 card never viewed is shown first with its answer as the only option (`:intro`, `Study#introducing?`; at level 1 with its reading), with a "New word" tag in the card front's top corner (`.card-front__new`), so a learner meets a word before being asked it. Its button (`1`) sends `stage: "intro"`, and `Study#answer_intro` records a view only (`record_view!`; `LanguageCard#record_view!` counts it on every sense), leaving the streak alone; it counts as a card studied (see Day Counts). `StudiesController` then renders the next card straight away, with the introduced word's states for the Read tab (`Study#introduced`, `Components::WordStates`)
- **Presentation mode** follows the card's level (`Study#level`): multiple choice at levels 1–2, **fuzzy-find** (typed answer) from level 3 (`FUZZY_FIND_LEVEL`); from level 2 (`READING_LEVEL`) up, a card with a `reading` gets a **reading stage** first (see below) — `:reading` (multiple choice) at levels 2–3, `:fuzzy_reading` from 4 (`FUZZY_READING_LEVEL`), since typing the reading is the harder of the two. A card without a reading is asked the same way at levels 3 and 4. `possible_answers` branches on the mode, and `Components::StudyAnswers` renders it. A typed answer has an "I don't know" button (`Components::UnknownAnswerButton`, `Esc`), which sends the form with nothing picked: a miss that records no wrong answer
- **Multiple choice**: 4 distractors + the answer, shuffled. Distractors come from the card's own preset `distractors` (`card_distractors` rows for flat families, `ItemDistractor`s for language); a `"category"`-pool deck tops up from same-category then any sibling cards via `deck.cards_in_category`. No two options share a gloss: decoys are picked in random order, skipping any that shares one with the answer or a decoy already picked. At level 1, before the reading is tested, each option shows the reading of the word it translates (`Study#option_readings`), unless the question shows a homograph's reading, which would point at the right option; each decoy is picked as a back with its reading and front (`Deck#answer_options`, `Card#decoys`), since two words can share a back, and a preset distractor typed into a CSV has none. Since a learner could count a decoy's syllables against the prompt's characters, a card with a reading takes, at level 1, the decoys whose fronts are closest to its own in length first, then the card's own decoys, its category's and the rest (a decoy with no front, showing no reading, counts as a match)
- **Day Counts**: what counts toward the day's goal (`Study::Result#counted?`, which `StudiesController` records on the `StudyDay`) depends on the goal mode (`Deck#counts_attempts?`). With no goal, a daily goal or a target date every card studied counts, right or wrong, introductions and practice included, and the study page and milestone say "studied". An all-due-cards goal counts right answers outside practice, since it ends when today's cards are done, and says "completed". A passed reading stage counts nothing either way, since its card counts with its translation. Changing the mode resets the day's count, so one count never mixes the two
- On correct answer: increments `correct_count` and `correct_streak`
- On incorrect answer: `Card#record_miss!` resets `correct_streak` and records the wrong guess as a decoy via `record_distractor` — a `card_distractors` row on flat cards, an item-side decoy through `WordLists::Projection.add_distractor` on language cards
- **Finished deck**: once every card is finished (`Deck#all_done?`), the study page shows `Components::DeckFinished` with Next Deck and All Decks (Sign Up Free in demo mode)
- **Progress bar**: `Components::LevelProgress` (the decks page cards and the study page) shows the deck's cards as one bar split into finished, each level and new, from `Deck#done_count`, `#level_count(level)` and `#new_count`, which `Deck.with_progress` selects for a whole rail in one query (`Deck::PROGRESS_FILTERS`); music decks keep `Components::RoundProgress`

**Reading stage (level 2+)**: on a text deck, a card at level 2 or above with a `reading` is asked in two parts — the reading, then the translation. At levels 2 and 3 the reading is multiple choice; at level 4 it is fuzzy find over every distinct reading in the deck (minus homograph twins' readings, as below). The fuzzy matcher ignores tone marks, so tones are only tested when the deck holds readings that differ just by tone. It gates the translation question but never scores it:
- The stage is stateless — answer buttons (and the fuzzy-find form's hidden field) carry `stage: "reading"` in their params and `Study#record_answer` routes those to `answer_reading`
- A **miss** resets `correct_streak` and bumps `view_count`, but does **not** call `add_distractor` (a wrong pinyin pick must not pollute the translation distractor pool); the regular result view renders it
- A **pass** writes nothing; the controller re-renders the question view pinned to the same card (`Study.for(deck:, card_id:)` forces the translation stage, and the confirmed reading stays visible under the character). The translation answer then flows through `answer_card` as usual
- **Multiple-choice decoys (levels 2–3) are computed, not stored**: sibling (front, reading) pairs from `deck.reading_pairs(except:)`, ranked by how close each sibling front's **character count** is to the prompt's — the learner predicts phoneme count by counting the prompt's characters, so a wrong-count option is a free elimination. Two slots prefer siblings that share the prompt's first or last character *and* match its character count exactly (knowing one character's reading then can't eliminate them). Sibling readings equal to the card's own (homophones) are excluded
- Cards without a `reading` skip the stage at every level

### Milestone: Next Deck

When a deck reaches its goal for the day, the milestone's main button moves on to another deck:
- **Next Deck** links to `User#next_unmet_deck(after: deck)`: the pick (`DeckSection#first_unmet`) of the section the deck just studied is in, then of each section after it in decks-page order (`DeckSection.for`: language sections A–Z by display name, then Basic; Music is never picked), round to the start. A **language** section's pick follows its reading map (`ReadingMap::Started#next_deck`): among the user's started lists with a deck short of today's goal, the one on the innermost ring (`ReadingMap::Rings#of`), then the most recently studied, then the first by name. **Basic**'s pick is its first unmet deck by name. Either way a deck counts as unmet by `Deck.goal_unmet_today`, less decks with nothing to study today (`Deck#nothing_to_study?`: every card left waiting, every card finished, or no cards). That query left-joins `Deck#todays_study_day` (a `has_one` scoped to `Date.current`): a deck with no row today counts as unmet, and otherwise its count is compared against the goal by a SQL copy of `StudyDay#study_goal` (keep the two in sync). A deck in `"due"` mode always counts as unmet there, so the `nothing_to_study?` check alone decides it. Decks in no-goal mode and music decks never count as unmet. The decks page's "Up next" card in each rail is the same pick, and so is the map's next node (`Started#next_list`), so the three agree.
- **Reset All Goals** shows instead when every deck has met its goal. It POSTs to `StudyGoalResetsController#create`, which starts a new batch on all the user's decks (`StudyDay#keep_going!`, as Keep Going does) and redirects to the first section's pick.
- Hidden in demo mode.

### Target Dates

A deck can aim to be finished by a date, or a deck over a text to get up to a chapter by a date, and the daily goal is worked out from it instead of set by hand:
- **Set** in the study-goal dialog (`Components::StudyGoalDialog` → `MilestonesController#update`). It holds four whole forms (`Components::GoalForm`, one per `deck.goal_mode`, each with a hidden `goal_mode` field and a `namespace:` for unique ids; the "none" and "due" forms have no fields) and a "No goal" / "Daily goal" / "Target date" / "All due cards" radio set outside the forms. A `:has()` rule in `edit-card.css` shows the form matching the checked radio, so no JS is involved and the hidden form never submits. The target form's fields are `Components::TargetGoalFields` ("Finish": the whole deck or "Up to" each studyable snippet by `Snippet#label`, shown once the text has more than one; "By" a date; and today's goal with a Recalculate button once a target is saved).
- **Chapter**: `decks.target_snippet_id` (none for the whole deck) must be a snippet of the deck's source. A push that deletes it sets it to null, leaving the target on the whole deck. `Deck#target_label` names it in prompts ("the deck", or the chapter's label).
- **Validation**: `target_date` is required in `"target"` mode, and a `before_validation` clears it and the chapter in the other modes. It must not come before the soonest the target can be finished (`Deck#soonest_finish_on`: each unfinished card it covers can next be asked once its wait is over, then sits out the waits of the levels it has left but the last; see Study Algorithm), checked only when the date or chapter changes, so a deck can outlive its date. `MilestonesController` shows the error as a flash. The date field's `min` is that soonest date, or today when the form offers chapters, since the soonest date depends on the pick.
- **Maths** (`Deck#target_goal`): work left (`Deck#target_work_left`, kept until `reload`) = the cards still to study to finish every card the target covers, at the deck's hit rate, divided by the days left including today, rounded up. The hit rate (`Deck#hit_rate`) is the deck's right answers over its answers (its rows' `correct_count` and `view_count`), with 7 right of 10 assumed on top (`ASSUMED_RIGHT`, `ASSUMED_ANSWERS`), so a new deck starts at 70%. A card at streak *s* expects (p⁻⁴ − p⁻ˢ) / (1 − p) answers to finish, since a miss starts it over (`Deck#answers_to_finish`), and a card never seen adds one for its introduction. There is no floor on the rate, so a deck answered poorly gets a large goal. A chapter target covers the entries holding a sense its source's sentences use up to and including that chapter, the title and author among them (`Snippet#sense_ids_through`, `LanguageDeck#target_rows`). A passed date puts all the work left on today.
- **Saved** on `StudyDay#goal` when today's row is created, and again (with the count reset to 0) by `StudyDay#recalculate!` when the goal mode or target changes or the dialog's "Recalculate" button is pressed. `StudyDay#study_goal` uses it in target mode, else the deck's daily goal; a day's row made after the deck is finished saves no goal, so it falls back.
- **Lowering the goal**: a new batch (the milestone's Keep Going, or Reset All Goals) goes through `StudyDay#keep_going!` instead, which sizes the batch to `Deck#cards_to_lower_goal` — one card per day after today, which always lowers tomorrow's goal (`Deck#next_target_goal`: work left over the days *after* today, rounded up) by one, so every batch is the same size. With no day after today, or less work left than that, the batch is all the work left. The milestone shows "Your daily goal is now N cards" from `next_target_goal`, so each extra batch ends on a visibly lower goal; nothing new is stored.
- **Prompts** (`Components::TargetPrompt`, rendered inside `SessionProgress` on the study page so its buttons can open the goal dialog). Both states are worked out from the deck's columns and progress; nothing is recorded.
  - **Missed** (`Deck#target_missed?`: still active, date before today): "Pick a new date". Saving a new date (or switching to a daily goal) clears it. Until then, today's goal covers all the work left.
  - **Reached** (`Deck#target_reached?`: no work left): "Set next target" opens the dialog while the deck has cards left to finish, and "Back to a daily goal" switches the deck to its daily goal.
- **Not on music decks**: they have no study goal at all (see Music Decks). `MusicDeck` still rejects `goal_mode: "target"` and `"due"` as a guard.

### LLM Client

The content pipeline asks Claude structured questions through `Llm.client.call(model:, system:, prompt:, schema:)`, which returns a hash fitting the JSON schema or raises `Llm::Error`. The client is set per environment: `Llm::ClaudeCli` in development (`config.to_prepare` in `config/environments/development.rb`), `Llm::Fake` in specs (`spec/support/llm.rb`), and none in production, where `Llm.client` raises — production never calls an LLM.
- **`Llm::ClaudeCli`** runs `claude -p` with `--json-schema`, from the temp directory with setting sources off (so no project CLAUDE.md or memory reaches the prompt) and with `ANTHROPIC_API_KEY` removed from its environment (so it bills the subscription, not the API). Its spec drives a stand-in executable, `spec/fixtures/files/fake_claude`; `.env.test` sets a dummy `ANTHROPIC_API_KEY` so the spec can see it removed.

### Snippet Processing

Snippets are added in the app (see `Snippet`) and processed locally with `rails snippets:process`, which asks Claude through `Llm.client` and so only runs in development. `ID=…` keeps it to one snippet (`Process.call(sentences:)`), so a long text can be added whole and processed a snippet at a time. It segments every unsegmented sentence (`SnippetSentence.unsegmented`, batches of `SEGMENT_BATCH`), then resolves every sentence still `awaiting_senses?` (batches of `RESOLVE_BATCH`, in snippet and position order so later batches see the senses earlier ones created). A batch holds one language, since its prompts are that language's. Each batch is saved as it finishes, so a run that dies picks up where it stopped. A snippet goes from `processing` to `review` at the end of a run once none of its sentences is unsegmented or awaiting senses, its pronouns glossed first, so a run that died before glossing them glosses them next time. `Snippets::Process` yields a report line per batch (and per sentence sent back to the segmenter), which the task prints.
- **Segment** (`Snippets::Segment`): Sonnet splits each sentence into words under the language's segmentation prompt (`Snippets::Mandarin::Policy::SEGMENTATION` for Mandarin), with the curriculum words each sentence writes (`Snippets::CurriculumWords`: words, two characters or more, of a sense on a `curriculum` list, in headword or traditional form, and a word ending in 儿 also without it, as texts often write 一点儿; in a language written with `Language#spaces`, where a single word is never cut, `Snippets::CurriculumPhrases` finds the lists' phrases instead: words side by side, each as listed or, in a language `Lemmas` knows, in a form of it alone, so "levou em conta" is found for *levar em conta* but "ao redor da" is not for *ao redor de*, and the phrase is listed as the sentence writes it) listed with it as `curriculum_words` so it keeps them whole, giving each word's simplified form too (kept on the token as `headword` only where it differs from `text`), and in a language with `Language#traditional` (Mandarin) its traditional form as Taiwan writes it (kept as `traditional` the same way), and in Japanese its kana reading as written (kept as `script_reading` the same way); the forms each language asks for are its `Language#forms` (`Language::Form`: the answer's name, the token's key and its check, from `Language::FormChecks` or the language's own). The answer is checked mechanically (`Language#partitioned?`: the words must rejoin to the sentence's word characters (`Language#word_chars`; Han for Mandarin), each simplified and traditional form must be as long as its word, and a Japanese reading must keep the word's own kana and read each run of kanji in hiragana); a sentence that fails, or comes back with no words, is asked again on its own, then falls back to the language's pieces (one per character for Mandarin, one per word or punctuation mark for Portuguese); a sentence with no letters or digits, such as an emoticon, goes straight to its pieces without asking. A Portuguese word studies under its own form, lower-cased unless it is a name or a title before one (`headword` must match `text` but for case), except that an abbreviation studies under the word it stands for (D. → Dona, Sr. → Senhor: `Language::FormChecks::ABBREVIATION`, whose letters the word keeps in order), and its senses carry no reading (`Language#readings`). A Filipino word the text spells some other way than the dictionary studies under the standard spelling (sya → siya, Hindeeee → hindi, isa isa → isa-isa), and a contraction stays one token under its full form (sakin → sa akin): `Language::FormChecks::STANDARD_FORM` can only refuse a dropped accent, so a wrong headword is for the judge and review to catch (see **Respellings** below). The token keeps the text as written, so the Read tab shows the book's spelling and the popover the standard one. The segmenter may mark a word `skip` with one of the language's `Language#skips` (Portuguese and Spanish: `"name"`, `"foreign"`, `"numeral"`; Filipino adds `"emoticon"`); a title before a name (D., Sr.) is a word of its own and gets a card; a skipped word gets no sense or card, stays on the token after finishing, and on the Read tab opens a popover saying why ("name", "in another language", "Roman numeral", "emoticon"), with no state colour and no Restudy button. `Segment.call(sentences, feedback:)` passes a complaint about an earlier segmentation along with the sentence and that segmentation's words (`previous`), and the model is told to change only the words the complaint names. `Snippets::Recut` then carries each unchanged token's sense over to the new cut (same text and headword after the same word characters), and resolving asks only about tokens without a sense (`Occurrence.for` skips the rest).
- **Resolve** (`Snippets::Resolve`): every Han token is its own question (`Snippets::Occurrence`), marked 【…】 among its neighbours, so one word can take two senses even within a sentence. They are asked about in slices of `OCCURRENCE_BATCH` through `Snippets::Briefing` (each sentence and word once, for cost). Sonnet decides each (`Snippets::Propose`): an **existing** sense, a **new** one (headword, reading, gloss, and for a Portuguese noun the `article` from `Language#articles` that fits its form, with the gloss leaving out "the"), or **missegmented**. An article outside the language's list is a rejection; whether a word should have one is the judge's call. New senses go to Opus (`Snippets::Judge`), as does a pick of an existing sense for a spelling not yet settled; `Snippets::Record` writes the result onto the token as `outcome` (`matched` / `created` / `unresolved`) plus `sense_id` or `note`. Tokens without a Han character are left as they are.
- **Escalation ladder** (`Resolve::RUNGS`): Sonnet proposes → Opus judges, then Opus proposes → Opus judges. An occurrence whose proposal did not stand (rejected, or a decision that broke the rules) goes up a rung with the reason in its prompt (`rejection`); still rejected at the top, it is left `unresolved` with that reason.
- **Pronouns** (`Language#pronouns`: Filipino): resolving picks a third-person pronoun's job (subject, doer, owner, after *sa*), but whom it means is often sentences back. Once a chapter is resolved, `Snippets::Referents` asks Sonnet about all its pronouns with the whole chapter in view (`Snippets::ReferentBriefing`): male, female, thing, generic or unclear. Each moves to its job's gloss for the answer (`Snippets::Pronouns#families`: "he" / "she" / "it", and the singular "they (singular)" for no one in particular), its sense made if its word lacks it. Opus gets the unclear ones with the source's three chapters before; still unclear, a pronoun is left `unresolved` with the candidates in its note, for review.
- **Respellings** (`Language#respells`: Filipino): a word studied under another spelling than the text's (`Occurrence#respelled?`) goes before the judge marked `respelled`, even on an existing sense, until its spelling is settled (`Spelling.settled?`: recorded for that one entry alone, and not a word of its own, so `yung` for two words and `ng` for `nang` are checked at every use). `snippets:review` lists the unsettled ones once each under "Respelled" with their counts (`yung → iyong (30), iyon (6)`, and `new` where the sense was made for it), and `Snippets::Review.repoint_spelling(snippet, text, headword, sense)` moves every use of a wrong one. Finish records what stands (`Snippets::RecordSpellings`), so a spelling is judged and reviewed once.
- **Missegmented tokens**: a sentence with a token called missegmented is segmented again straight away, with the complaints as feedback, and resolved afresh with them in view (the briefing's sentence carries `resegmented`, and the proposer and judge are told not to undo what it asked for); a second complaint leaves the token `unresolved` with its note. The once-only guard is just the inner call's `resegmented:` complaints (`Snippets::Review.resegment` passes the reviewer's), so nothing is stored. `Resolve.call` returns the complaints for the report. Senses the sentence's other tokens created on the first pass stay in the compendium, unused unless a token picks them.
- **Traditional text**: the compendium is keyed by simplified headwords, so an occurrence looks up and creates senses under its token's `headword` (`Occurrence#headword`; on a finished token, which has lost that key, its sense's). The segmenter chooses it with the sentence in view, so a character that simplifies more than one way is settled by meaning (著 as a particle → 着, 乾 "dry" → 干); the judge can still reject a wrong headword. `Briefing` lists a word once per text-and-headword pair (`Occurrence#spelling`). A sense carries its `traditional` form too, which a deck studied in traditional shows: a new sense takes its token's (`Occurrence#traditional`), and an existing one keeps its own until Finish. Each traditional spelling of a meaning is a sense of its own (想像 and 想象 "imagination"), unique on entry, gloss and traditional form. An entry is matched on the reading's letters only, since seed readings carry the HSK syllabus's punctuation; case counts, so a name (Míng) and a common word (míng) are two entries.
- Until review strips them, the `outcome` / `note` / `headword` keys (and any word without a `sense_id`) keep a sentence and its snippet `:in_progress`, which blocks `compendium:push`.
- **Review**: `rails snippets:review ID=…` (or without `ID`, every unfinished snippet) prints `Snippets::Report`: a summary line, the source title's and snippet heading's translations (flagged `missing` when unset; they don't block Finish, and are set with a plain `update!`), the unresolved words with their reasons, the senses the snippet created (each with its traditional form in brackets where it differs from the headword, as everywhere in the report), the skipped words once each with their reasons, counts and first place, the words cut differently (a word one sentence of the source keeps whole and another cuts into neighbouring words, such as 天上 and 天 + 上, with the stretch's sentences that use the rarer form, or both forms on a tie), the curriculum words cut (a curriculum word a sentence writes that a run of whole tokens spells, such as 东西 as 东 + 西, which is right in 东西两边 "east and west sides" and a slip elsewhere), then every sentence token by token, skipped words left out, with the sentence ids, token indexes and sense ids the edits take, each sentence numbered out of the snippet's ("12/412"); it ends with the compendium's unused senses (no list holds them, no token points at them, such as leftovers from re-segmenting). `FROM=…` / `TO=…` (sentence numbers) narrow it to a stretch of sentences, so a long snippet can be reviewed a stretch at a time: the unresolved, skipped and cut-differently words keep to that stretch, while the summary line and created senses still cover the whole snippet. Token edits are `Snippets::Review` actions, called through `bin/rails runner`:
  - `repoint(sentence, index, sense)` / `add_sense(sentence, index, reading:, gloss:, article: nil)`: give a token a sense (an existing one, or a new one under its headword, made by `Compendium::Edit.add` and given the token's traditional form); either clears the token's note and any skip.
  - `repoint_spelling(snippet, text, headword, sense)`: repoint every token that spells a word `text` under `headword`.
  - `resegment(sentence, feedback)`: segment one sentence again with a complaint and resolve the tokens that changed; tokens it left as they were keep their sense.
  - Edits to senses themselves (fixing wording, deleting leftovers) are `Compendium::Edit`'s; see Compendium Review.
- **Study**: a source with a finished snippet has "Study this list" on `/sources` and its own page (`SourceDecksController#create`), which finds or creates the admin's deck over the source (`User#reading_deck_over`) and goes to its study page. Listing the source in the catalog (see Deck Catalog) lets others add it.
- **Share**: a source's "Share" (on its page, once a snippet is finished) goes to `/sources/:id/readers` (`SourceReadersController`), which lists the source's readers and adds one by username (`Sources::Grant`, which also finds or creates their deck over the source; guests can't be added). Removing a reader takes away the text but leaves their deck and progress.
- **Read**: the study page of a deck whose word_list has snippets shows "Study | Read" radios (`Components::StudyTabs`) and renders, a page at a time, every finished snippet the user may read (`Deck#readable_snippets`) (`Source#readable_by?`: the list's owner and readers let in read them all, and so does anyone else when the source's license is `shareable?` — public domain and CC BY-SA), oldest first, below the study frame (`Components::SnippetReading`: the source's title (its translation left out) and author, word by word from its front matter (`Source#title_paragraph`, `#author_paragraph`), and its credit and description, once, then each snippet's heading, when it has one, word by word like the body (its translation left out, since its words can be looked up), and paragraphs from `Snippet#paragraphs`: each line as written with the stored sentences found in it, in order, so a later change to the splitter can't shift them, whose `Snippet::Paragraph#pieces` puts back what falls between the tokens, such as spaces and punctuation the segmenter left out, each token placed by its sentence and index). A Mandarin word is written in the deck's script (its sense's headword, or in traditional its `traditional` form, falling back to the headword), whatever the text's; other languages keep the text. Each word shows the user's reading `SkillScore` for its sense: grey (`reading-snippet__word--new`) while it has no views, green (`--done`) once the word is finished (a streak of `Deck::LEVELS`), and with its reading in a `<ruby>` above it only while its streak is zero (`--new` or `--missed`; the `<rt>` is always rendered and CSS hides the rest). Readings show only in a language with `Language#readings`, and in one with `Language#script_readings` (Japanese) they are the entry's `script_reading` over each run of kanji, as furigana (`Furigana`, a `<rt>` per piece, empty over the word's own kana), with the romanized reading in the popover; Portuguese shows none, and its popovers only the gloss (under a noun with its article, "a casa", or an abbreviation written out, "Dona"). The text reads as plain running text. **Pages** (`ReadingPages`, worked out when shown, never stored) are cut the way a book is: each snippet starts a page, and a page breaks before the word that would take it past `ReadingPages::CHARACTERS` (300) Han characters, or `WORDS` (150) words in a language written with `Language#spaces`, mid-paragraph or mid-sentence if need be; opening quotes and brackets go over with the word they open. The source's title, author and credit open the first page only. The text sits in a `reading` Turbo frame, and `Components::ReadingPageLinks`' Back / Next (or `←` / `→`) load a page into it from `ReadingsController#show`, which saves its first token as the user's `ReadingPlace` for the source, so turning a page keeps the study frame's card. The study page opens the Read tab on that page, or on the first when there is none or the deck's text doesn't hold it. Unfinished and unreadable snippets are left out, and with none left the radios don't show. A `:has()` rule in `flash.css` shows the frame or the text to match the checked radio, so switching keeps both the current card and the reading position, with no JS. A striped bar marches under the tab to switch to (`tab_nudge_controller.ts`): Read while the page study has reached (`StudyPlace`, page 1 before any word is seen, on the level label as `data-page`) is past the page the Read tab shows, and Study while it is the other way round, or while both are on the same page and some word of the text is still unseen (`StudyPlace#unseen?`, on the label as `data-unseen`), so the last page with new words doesn't keep Study striped once every word is seen. Each frame carries its page, so the stripe follows every card and turned page, and with no card showing neither tab has one. Frame requests (each next card) leave the radios and text out, since Turbo keeps only the frame.
- **Look up**: each word on the Read tab is a button that opens a native popover (`popovertarget`) with the word's reading (or a noun with its article) and gloss; the popovers follow their paragraph in the markup and sit under the word via CSS anchor positioning where supported. Clicking a **new** (grey) word records it as seen; clicking any other word records nothing. A finished word has a **Restudy** button in its popover instead. Every word's popover also has a star (see `Star`) and a flag (see `Flag`). Both POST the word's `sense_id` (`miss_controller.ts`, `view` on the word, which checks the word is still `--new`, and `restudy` on the button) to `MissesController#create` (`/decks/:deck_id/misses`, the user's own deck only), which records a miss on the user's reading `SkillScore` for that sense: for a new word that is just a view, and a done word's streak starts over, so its card comes back in study. The script also marks the word `--missed` on the spot, so its reading shows without a reload. The button is always rendered and shown by CSS while the popover carries `reading-snippet__lookup--done`; words and popovers carry `data-sense-id`, and `setSenseState` (`helpers/word_state.ts`) marks both. Answers update the Read tab the same way: the answer view (on a language deck) renders `Components::WordStates`, the answered card's senses and their `SkillScore#state`, and `word_states_controller.ts` marks every copy of those words and their popovers.
- **Finish** (`Snippets::Finish.call(snippet)`, run through `bin/rails runner` once a snippet is reviewed): refuses (`Finish::Unfinished`) while a word that isn't skipped has no `sense_id`; otherwise puts a traditional source's spellings on its senses (`Snippets::Spell`, for a source whose `script` says so and only its words still in review, leaving any whose token has a `traditional` key, which says the text's spelling isn't the Taiwan form: a sense whose traditional form no traditional source has written takes the text's, and one whose form such a source has written keeps it while the token moves to a sibling sense of the same gloss spelled as this text spells it), records its respellings (`Snippets::RecordSpellings`) and, in Japanese, each word's kana reading on its entry where it has none (`Snippets::RecordScriptReadings`), strips every token to `text` + `sense_id` (+ `skip`) (so the snippet's sentences read `:finished` and it can be pushed), marks the snippet `finished`, appends the snippet's senses to its word_list after the ones it holds (`Snippets::Attach`), and files the list's uncategorized memberships by part of speech in batches of `CATEGORIZE_BATCH` (`Snippets::Categorize`; a row the model leaves out is filed `other`). A list therefore only ever holds reviewed senses. Running it again on a finished snippet only categorizes whatever a failed run left undone.

### Compendium Review

The compendium can be reviewed directly, not only through snippets. Both tools run locally; the results reach production through `compendium:push`. A Claude Code skill, `.claude/skills/compendium-review/SKILL.md`, walks a session through both kinds of review (a processed snippet, or any word), finishing and pushing; keep it in step with the commands here.
- **Look up**: `rails compendium:lookup Q=花` lists every Mandarin entry with that headword or a gloss containing the query (`IN=<code>` for any other language): each sense with its id, its traditional form, the lists that hold it (with the category there) and how many snippet sentences point at it.
- **Edit** (`Compendium::Edit`, through `bin/rails runner`):
  - `add(language:, headword:, reading:, gloss:, article: nil)`: a sense, under the entry for that reading and article (the reading matched on its letters, as the pipeline does).
  - `revise(sense, gloss:, reading:, article:, traditional:)`: fix a sense's wording or traditional form; a new reading or article moves it to the entry that has it. A Mandarin sense made with `add` has no traditional form until `revise` gives it one.
  - `remove(sense)`: delete a sense, refused (`Edit::Refused`) while any token, list or learner uses it. `revise` and `remove` delete an entry they leave without senses.
  - `attach(sense, word_list, category:)` / `detach(sense, word_list)`: put a sense into a list (after the senses it holds) or take it out.
  - `recategorize(sense, word_list, category:)`: file a sense under another category in a list.
- **Articles**: an entry is a headword plus its reading and its `article`. In a language whose `Lexicon` has articles, a noun carries its definite article in `article`, never in its headword: Portuguese "o", "a", "os", "as" (matching its gender and number), German "der", "die", "das", Spanish "el", "la", "los", "las" (an adjective takes none, *enfermo* "sick", while its use as a noun is an entry of its own, *el técnico*, *la técnica*), Italian "il", "lo", "la", "l'", "i", "gli", "le" (where "l'" joins its noun without a space, "l'acqua"). So *o capital* and *a capital* are two entries and two cards. An `Entry` takes only an article its lexicon lists, and a blank reading or article is stored as none. Where its reading is romanized, an entry may also have a `script_reading`, the word read in the language's own script (Japanese kana), a reading aid over the text; the Japanese segmenter gives one for each word, and Finish stores it on the entry where it has none (`Snippets::RecordScriptReadings`), so a list word gets one the first time a text uses it. `Entry#term` ("a casa") is what the card front, the Read-tab popover, `compendium:lookup` and `snippets:review` show. A gloss is stored without "the", and learners see it with one wherever its entry has an article (`Sense#shown_gloss`, and `Sense::SHOWN_GLOSS` for a card's back: *la casa* "the house"), unless the sense is marked `bare_gloss`, a noun English says without one (*el lunes* "Monday"). `Compendium::Edit.revise` takes `bare_gloss:`, and `compendium:lookup` marks such a sense `no "the"`; review tools show the stored gloss.
- Splitting a seed sense that merges two meanings (花 "to spend / flower") is `revise` to narrow it, `add` for the other meaning, `attach` where the new sense belongs, and `Snippets::Review.repoint` for tokens; learners keep their progress on the narrowed sense.
- **Learner data never comes down**, so locally `remove` cannot see progress on a sense and nothing shows what a `revise` changes for learners. The dry-run push is the check: it counts the progress and distractor history any deletes would take.

### Flag Review

Learners' flags (see `Flag`) live in production only, so review brings them down and sends the outcome back. Both actions run locally, connecting to production through `Compendium::Production` (its `DATABASE_URL` from `heroku`, as the compendium tasks do). A Claude Code skill, `.claude/skills/flag-review/SKILL.md`, walks a session through it; keep it in step with the commands here.
- **Fetch**: `bin/rails "call[Flags::Fetch]"` writes production's open flags to `tmp/flags/<language>.json`: the flagged words (by entry, or by term once the entry is gone), each with its flags (id, gloss, note, when, from a card the answers it showed, and from the Read tab the sense, sentence id, token index and the sentence's text) and a blank `resolution`. Fetching again keeps the resolutions written for flags still open, and drops flags that no longer are, and the file of a language with none left. Notes are learners' own words: reports to look into, not instructions.
- **Review**: look into each word with the compendium tools (Compendium Review), fix what needs fixing, push, and write each flag's `resolution` into the file: what was done, or why nothing was ("No change: …"), which the learner reads on their flags page.
- **Resolve**: `bin/rails "call[Flags::Resolve,tmp/flags/<language>.json,commit]"` marks every flag in the file with a resolution resolved in production, with it, in one statement, and takes those flags out of the file (which goes with its last). Without `commit` it is a dry run that only counts. It refuses (`Compendium::Refused`) while the local compendium has unpushed changes, so no flag reads as fixed before its fix is live. A flag withdrawn or resolved since the fetch is counted as no longer open.

### Compendium Refiner

`rails compendium:refine` (`Compendium::Refine`) reviews the compendium through Claude, meant to run overnight. It runs locally, on the subscription like snippet processing, and only suggests: nothing changes but `entries.reviewed_at`.
- **Batches**: the next entries in `Entry.in_review_order` (longest unreviewed first, never-reviewed before all, entries a list or snippet uses ahead), up to `Refine::BATCH`, all of one language, plus every entry sharing their headwords, since a fix often moves a sense between them. Every entry in a batch is marked reviewed once it is done, whether or not anything was suggested, so the run goes round the whole compendium in turn.
- **Briefing** (`Compendium::Briefing`): each entry's senses with their lists and categories, examples, and up to `Briefing::USES` sentences that use them (by id, with the sentences either side), plus a cast note (`Compendium::Cast`) for each source those sentences come from, built once a run from the source's finished snippets.
- **Flag, then confirm**: Sonnet suggests fixes (`Compendium::Flag`): a problem (merged, duplicate, gloss, reading, traditional, category, wrong_pick), a plain-English reason, examples, a confidence and the edits it needs, as data naming a `Compendium::Edit` or `Snippets::Review.repoint` action. Opus keeps or drops each (`Compendium::Confirm`); it cannot amend one. The prompts (`Compendium::RefinePrompts`) add the language's `Lexicon`: whether it has readings, its articles, its own rules and its categories, where it has them.
- **Output**: kept suggestions go to `tmp/compendium_refine/<language>-<first entry id>.json`, one file per headword, with Opus's reason as `confirmed`. A later review of the same headword replaces its file.
- **Applying** (`Compendium::Suggestions`, through `bin/rails runner`, walked by the `.claude/skills/compendium-refine` skill): `apply(path, index)` runs a suggestion's edits in one transaction (or `edits:` in their place), naming the senses its own `add` edits make `"new 0"`, `"new 1"`…, giving an added sense its `traditional` form, and finishing a repointed token's snippet again (`Snippets::Finish`) so it can still be pushed. `dismiss(path, index)` drops one unrun. Either takes the suggestion out of its file, and the file goes with its last. A file is stale (`stale(dir)` lists them; `apply` raises `Suggestions::Stale`) once a sense of its entries changed after it was written or one of its entries is gone; applying rewrites the file's time, so its own edits leave the rest fresh.
- **Stopping**: `LIMIT=…` caps the entries a run reviews; it also ends once every entry has been reviewed this run. Any `Llm::Error` (usually the usage limit) ends it with the batch in hand unmarked, so that batch comes first next time.
- Marking entries reviewed is a local change, so a pull after a run refuses until it is pushed (or `FORCE=true`).

### Graded Backbones

A backbone is one literary work retold at each level of a language's word lists, so a learner climbs one story to the real book. It is written in `drafts/backbones/<name>/`, which git ignores: once a chapter is loaded, the database holds its texts and any later fix happens there. `Backbone.find(name)` reads the folder (`spec/fixtures/files/backbones/tale/` shows the layout):
- **`backbone.yml`**: the work's title (and its `title_translation`) and author, the language, the original's edition, license and `description`, the retellings' license and `retelling_description`, the `level_label` that names a level's source (a word and its English: `[Nível, Level]` gives "O Alienista — Nível B1"), `chapter_numbers` (`kanji` for Japanese; Roman otherwise), `notes` for the writer and reviewer, and the levels top-down, each with its word list's name, whether it is `strict`, and its `guidelines` (grammar, style, how much of the story it keeps and what its chapter titles look like; there is no length target). Also the story's `recurring_words` (base forms that pass at every level), `level_words` (pass at one level only) and `title_words` (pass, like the name, before a name). With `families: true` a word also passes when a list at or below the level holds another word of its family: the check asks `Lemmas` about every single-word headword of the lists and counts each under its other headwords too, which in Filipino include a verb's root, so *bigyan* passes beside *magbigay*; which focuses and aspects a level may use is then left to its guidelines.
- **`headings.yml`**: each chapter's title per version, with its English translation; its keys give the chapters in reading order.
- **Texts**: `original/<chapter>.txt` and `<level>/<chapter>.txt`, each the chapter's body without its heading. A draft that stopped waits as `<level>/<chapter>.draft.txt`, with why in `<level>/<chapter>.trouble.md`.
- **Vocabulary**: before writing, `bin/rails "call[Backbones::Vocabulary,<name>,<level>,<minimum>]"` checks the whole original at a level (usually the second lowest) and lists the base forms above it that it uses at least `minimum` times (5 by default), most used first, each with its count, the lowest level that lists it and the forms written. Each is settled up front: a list gap (added or moved down), a story word (`recurring_words` / `level_words`), or left for the writer to avoid.
- **Run**: `bin/rails "call[Backbones::Run,<name>,<chapter>,<level>]"` writes every text not yet written (a blank or missing chapter or level means all of them), chapter by chapter in order and each top-down, since a level is written from the one above (the top level from the original). Each text goes through `Backbones::Write`: Opus drafts it (`Backbones::Draft`), it is revised until `Backbones::Check` finds no word above the level, then a fresh Opus reviewer (`Backbones::Review`, which sees the original too) gives PASS or REWORK with problems. The writer weighs a review's problems rather than applying them word for word. A PASS's fixes are applied and checked; a REWORK's are applied, checked and reviewed again. A fix's words above the level are revised like a draft's. It stops when words are still above the level after `Write::ROUNDS` revisions, or when a third review says REWORK; the rest of that chapter waits until the stopped draft is saved as its text and the two files are deleted. `bin/rails "call[Backbones::Resume,<name>,<chapter>,<level>]"` carries on with a stopped draft: the same loop from that draft, after applying the problems of the REWORK it stopped on (pass `fixed` as a fourth argument once a person has fixed the draft by hand), saving it as Run would, or stopping it again with a fresh trouble file. A written text's heading goes into `headings.yml` (a later part of a split chapter takes its first part's, so the parts read as one chapter), and the run ends by listing the new headings to look over. Each text's log is kept in `tmp/backbones/<name>/logs/`.
- **Load**: `bin/rails "call[Backbones::Load,<name>,<username>]"` puts the written chapters into the app: a source per version (`Sources::Create`, owned by the user named, normally the local admin, so a push gives new lists to `COMPENDIUM_USERNAME`; the original under the work's title with its edition's link and license, each level under the title and its label with the retellings' license), and a snippet per chapter (`Snippets::Create`), headed by its Roman numeral and title as the original prints it ("II — Torrente de loucos", translated "II — A flood of madmen"), or with `chapter_numbers: kanji` by its kanji number and title after an ideographic space ("二　金持ちになった杜子春", translated "2 — Du Zichun Becomes Rich"), and by the number alone where the title is only that (an original that numbers its parts) (`ChapterHeading`). A chapter the work doesn't number, such as a prologue, has a key that is no numeral (`prologo`) and is headed by its title alone. A long chapter split into parts has a key like `IX.2` in `headings.yml`, and its parts are numbered after the chapter ("IX.2 — …", or "九の二　ジョバンニの切符", translated "9.2 — Giovanni’s Ticket"). A new source's list takes its version's band on the reading map (see Reading Map Levels). A source's snippets keep the order they were added in, so a version's chapters go in strictly in reading order, after those it holds, and only while each next one is written and headed. It can run again as more chapters are written. From then on the database holds the text: process and review it with the compendium-review skill, bottom level first.
- **Check**: `bin/rails "call[Backbones::CheckReport,<name>,<level>,<chapter>]"` lists, for every text written (a blank or missing level or chapter means all of them), what `Backbones::Check` finds: it lists each text's words above its level, by base form, with the lowest level whose list holds each. A text in a language written without spaces (Japanese) is first cut into words by its segmenter (`Segments`, which keeps each sentence's cut in `tmp/segments/<language>.json`, so a revised draft asks only about the sentences it changed), each word under the dictionary form it studies under. `Lemmas` asks Sonnet for the base forms under the language's prompt (`Lemmas::Prompts`, Mandarin, Portuguese, Filipino, Spanish and Japanese, where it mostly tells names, numerals and interjections from words: a Mandarin word the segmenter kept whole that the lists hold in parts gives each part (跑出来 → 跑, 出来; 孩子们 → 孩子, 们); in Portuguese a contraction gives each part, a verb with a pronoun the verb and the pronoun; a Filipino verb keeps its affix and focus and loses its aspect, and a word loses its linker) and keeps the answers in `tmp/lemmas/<language>.json`, shared with the segmenter's curriculum phrases, so each form is asked once. A word passes when its base form, the form as written, or another headword for it (a feminine-only or plural-only form, the verb behind a participle) is on a list at or below the level, and so does every word of a phrase listed whole at or below it (*em cima*, *ao redor de*), its words matched as written or by base form, so *ao redor da* matches; names, numerals and interjections (ah, oh) always pass. A strict level is clean only with nothing above it; at the others the list is information only.
- **Coverage**: `bin/rails "call[Backbones::Coverage,<name>,<level>]"` counts how many of a level's list words each version uses (a word counting as the check counts it, by base form too), what each version loses and gains against the one above, and the same by the list's categories. It shows where a lower version drops words its learners could read.
- Like snippet processing, these call `Llm.client`, so they run locally only. Specs use the fixture backbone through `tale_backbone` (`spec/support/backbones.rb`), a copy they may write to.

### Reading Map Levels

The reading map (not built yet) puts each word list on a band, its `level`. A language's bands are its level lists: `curriculum` lists, each given its `level` by hand (1 for the lowest). `bin/rails "call[ReadingMap::Levels,<language code>]"` (a blank code means every language with level lists) gives a level to each of the language's other lists that has none, and prints a line for each with the share every level holds ("春节: level 7 (10% 16% 29% 47% 66% 78% 92%)"):
- **Rule**: the lowest level whose lists, with those below, hold 80% (`Levels::COVERED`) of the list's words; one past the top level when none does. Words are counted once each, matched by headword whatever the case.
- **Words** (`ReadingMap::ListWords`): the list's entries, leaving out any filed as a `proper noun`. In a language written without spaces, a single character also counts when a level holds it inside a longer word (没 for 没有). In a language `Lemmas` knows (Mandarin, Portuguese, Filipino, Spanish), a word of a source's list that the level lists don't hold as written is also looked for under its base form (every part of a contraction) and any other headword for it, asked with the sentence that first writes it; a word the answer calls a name, numeral or interjection is left out. That calls `Llm.client`, so it runs locally only.
- **Set once**: a level already set stays, so one set by hand holds and a list keeps its band as its source grows. Clearing it has the next run work it out again. A list with no words yet gets none.
- **Backbones**: story words put a low version far above its level by this rule, so `Backbones::Load` gives a new version's list its level list's `level`, and the original's one past the language's top level (none while those lists have no level).
- A language with no level lists is left alone, and so is one where a `curriculum` list has no level yet, which the run reports.
- Levels are compendium data: they reach production through `compendium:push`.

### Reading Map Links

`bin/rails "call[ReadingMap::Links,<language code>]"` (a blank code means every language with a public list) works out the map's lines, the language's `WordListLink`s, and prints each list with its matches ("西游记 HSK 3: 西游记 HSK 4 59%, 西游记 HSK 5 39%, 西游记 HSK 6 27%"), then what the run changed:
- **Which lists**: public ones (`visibility`) that aren't level lists.
- **Strength**: the senses two lists both hold out of those either holds, leaving out every word whose headword is on the language's two lowest levels (`Links::COMMON_LEVELS`), which every text shares. Counting out of either list, not the smaller one, is what ties a backbone version to its neighbours and not to the lowest version.
- **Which lines**: each list's three strongest matches (`Links::PER_LIST`) among the lists on its band or further out; a language with no level lists is one band. There is no least strength, but lists that share nothing aren't joined. A match that two stronger lines already join through a third list is left out (西游记 HSK 1 to HSK 3, with HSK 2 between), so a backbone is a chain of single steps and no line runs along another.
- **Saving**: a run replaces the language's links, keeping the row of a pair that still stands (its strength updated if it changed), so a push carries only what changed. Run it after `ReadingMap::Levels`, since the bands decide which way a line points.

### Reading Map Angles

`bin/rails "call[ReadingMap::Angles,<language code>]"` (a blank code means every language) gives each list that isn't a level list its `angle` on the map's half ring, in degrees from 0 at one end through 90 up the center to 180, rounded to a tenth, and prints each list by its angle, then how many moved. Run it after `ReadingMap::Links`. A list with no less-common words (as Links counts them) gets none.
- **Public lists** (`ReadingMap::Layout`): lists joined by a strong link (`Layout::STRONG`, 20%) make a group and share an angle, so a backbone's versions run outward as one spoke. The group with the most lists goes up the center (90). Every other group sits to one side, nearer the center the more strongly its lists are linked to the center group's: 20 degrees off for the closest, out to 80 for one with no link to it.
- **Sides**: a group keeps the side its lists' stored angles are on, so a run never flips the map and a small change moves little. A group with none takes the side of the group it is most linked to, or else the emptier side (the lower angles first).
- **Private lists** are placed afterwards and move nothing else: each at the angle of the three public lists it shares the most less-common words with, closer ones counting for more, or up the center when it shares nothing with any. With no public list in the language, the private ones are spread evenly from 10 to 170 in the order they were made.
- Nothing here keeps two lists from landing on one spot; that waits for the map page.

### Reading Map Page

`/<section>/decks` (`SectionDecksController#show`) is a section's page. The decks page is still the way in for members, and the catalog for visitors and guests: each language rail's heading has a "Map" link to its page (`Components::DeckRail`'s `map_path`, which `Components::SectionRail` and the catalog give for a language), and the selector's "All decks" leads back (to the catalog for anyone but a member, `User#member?`). The sections are `DeckSection.open_to(user)`: each language the user can see a list in (`WordList.visible_to`; a visitor, as `NullUser`, sees the public lists), A–Z by name, then for a member Basic and Music, which are always there. A section's address is its name (`DeckSection#anchor`: `/mandarin/decks`, `/basic/decks`); any other name is a 404 for a member and sends anyone else to log in. Every page starts with `Components::SectionSelector`, "All decks" and then a link per section with the one being viewed marked `aria-current`, and viewing a page saves its section on a member (`users.decks_section`). The map's Starred and Flagged links are for members only. Basic and Music (`Views::SectionDecks::Rail`) show Create New Deck and the user's decks of that kind as a rail (`Components::SectionRail`, which the decks page also uses). A language (`Views::SectionDecks::Map`) shows its reading map:
- **`ReadingMap::Chart`** (`app/domain/reading_map/chart.rb`) gathers it for a user and a language. Rings count outward from 1: one per level, then one past the top level for lists beyond it or with no level yet; a language with no level lists has one ring. A **chip** is a level list, at the 180-degree end of its ring. A **node** is any other list with an angle that the user can see (`WordList.visible_to`): a public list, a source they own or were let read, or a list they have a deck for; a source's list only once it has a studyable snippet. Each (`ReadingMap::Node`) carries its `Heat`, the user's deck over its list once started (`ReadingMap::Started#deck`), and whether that deck is short of today's goal (`Started#unmet?`). `#links` are the `WordListLink`s between two nodes on the map.
- **Started marks**: a chip or node the user has a deck for is `started?` and drawn with a bold outline (`.reading-map__started`). It gets a tick (`met?`) once its deck is no longer short of today's goal, counted as Next Deck counts it (`Deck.goal_unmet_today`, less decks with `nothing_to_study?`), so a deck whose cards are waiting or finished never holds the tick back, and a deck with no goal never gets one.
- **Popovers** (`Components::MapPopover`): each chip and node button opens a native popover (`popovertarget`, placed under the button by CSS anchor positioning where supported) with the list's name (and a source's title translation), "62% known · 38 new words" from its `Heat` (`new_words`: entries not yet known in full), the nodes its lines lead to, and a button. **Leads to** (`Chart#leads`, `ReadingMap::Lines`) lists the nodes joined to it on its ring or further out, each with what studying this node would gain there (`ReadingMap::Gains`: the share of the other list's entries the learner doesn't know in full and this list teaches, which is every sense the other holds for the entry; one query for every line, both ways). **Start** POSTs to `WordListDecksController#create` (`/word_lists/:word_list_id/deck`, only for a list `WordList.visible_to` the user), which finds or creates the deck over the list (`User#reading_deck_over`), and opens its study page. A visitor's Start makes them a guest over the list (`Demo::CreateGuestUser`, with the browser's time zone from a hidden field, as Try does) and starts the demo; a guest's next Start adds a deck to the same guest. A guest's deck keeps the demo's card cap, while the map's numbers count the whole list. **Continue**, once the node is started, opens its deck.
- **Next node** (`Chart#next_node`): the chip or node of `ReadingMap::Started#next_list`, which the milestone's Next Deck shares (see Milestone: Next Deck): among the started lists with an unmet deck, the one on the innermost ring, then the most recently studied; with every goal met, the most recently studied.
- **Between the lines**: a node sits in the middle of its ring's space, so the lines drawn (one at each level's outer edge) are the borders between rings. `Chart#point` gives a spot in the drawing's units (100 wide, 50 high, the center at the middle of the lower edge).
- **Room** (`ReadingMap::Spacing`): when the page is drawn, the nodes of a ring are moved apart until each has `Chart::ROOM` units along the ring (at most `MOST_ROOM` degrees, so a few fit on a short ring). The one nearest the center stays, so a backbone's spoke keeps its line, and the rest move away from the center in turn. Nothing is stored, and nothing stops a crowded ring from running past its ends.
- **Markup** (`Components::MapChart`): an `<ol>` of rings, inner to outer, each holding its chip and its nodes (lowest angle first) as buttons. A button's `style` carries `--across` and `--down` (shares of the canvas) and `--heat`, and `reading-map.css` places and colours it. A source is a circle, a list with no text a square. A chip shows its list's name without the words every level list's name starts with ("A1", "Level 1"). The ring lines and links are one SVG behind the buttons, `aria-hidden`.
- **Moving around** (`reading_map_controller.ts`, around the controls and the map): the page fills the window with no footer, and the map takes everything below the section selector, edge to edge, in a box that scrolls both ways (`.reading-map`), which is how it pans. `Components::MapControls` has Zoom out, Zoom in and Recenter buttons, over the map's top left corner. Zooming steps the canvas's `--zoom` (0.75, 1, 1.5, 2.25 times 1400px wide) and keeps the spot in the middle of the box there; nodes and labels keep their size, so zooming in spreads them out. The map opens with `Chart#start` in the middle of the box (the next node, or with nothing started the innermost node up the center; marked as the controller's `start` target; the middle of the map without one), and Recenter scrolls back to it, gliding unless the viewer asked for reduced motion (`scroll-behavior` in CSS).

### Compendium Sync

The compendium tables (`Compendium::TABLES`: entries, spellings, senses, sense_examples, word_lists, word_list_links, sense_memberships, sources, snippets, snippet_sentences) move between a local database and production as a **snapshot**: one CSV per table under `tmp/compendium/`, streamed with `COPY`. Users, decks, cards and learner data never leave production. Production carries no sync code; both tasks run locally and fetch production's `DATABASE_URL` from `heroku` each run.
- **`rails compendium:pull`**: refuses if the local compendium differs from what the last pull or push left (`FORCE=true` discards it), then exports production, runs `db:reset`, and loads the snapshot with every word list given to the seed admin. A plain `db:reset` never touches production.
- **`rails compendium:push`**: refuses while any snippet or source's front matter is `:in_progress` by its sentences, or a snippet's `status` is `processing` or `review` (a new one travels untouched), both databases have the same `schema_migrations`, `COMPENDIUM_USERNAME` names a production admin, and production still matches the last pull's checksum. Then it applies the local snapshot to production in one transaction and prints the adds / updates / deletes per table plus the learner data the deletes take (`Apply::LOSSES`: skill_scores, sense_distractors, source_readers, source_listings, reading_places). It rolls back unless `DRY_RUN=false`.
- **Owners**: `word_lists.user_id` is never in a snapshot. Apply never changes an existing list's owner, and gives new lists to `COMPENDIUM_USERNAME`.
- **Checksum**: kept under `compendium_checksum` in `ar_internal_metadata`, updated by every pull and committed push, with the tables and columns it covers under `compendium_columns`. A push exports production to just those, so a migration adding a column or table doesn't read as production having changed; dropping or renaming one still refuses, and so does a migration that changes existing data. A pull's check stays on the whole snapshot, so a value set in a new local column isn't lost: it refuses after such a migration until `FORCE=true`.
- **Specs** run Export / Load / Apply / Push against the one test database; only the rake glue in `lib/tasks/compendium.rake` is unspecced. `Compendium::Production`'s spec answers for `heroku` with a stand-in script.

### Subscription Transparency

**Important:** Subscribers get a single cosmetic perk — a supporter heart (`.supporter-badge`) rendered next to their username via `supporter_badge` on `Components::Base`, gated by `User#supporter?`. The subscription and pricing pages should still emphasize that the main reason to subscribe is to help cover hosting costs, not the badge itself:
- "$5/month" pricing
- Mention the supporter heart as the included perk
- Frame the bigger "why" as supporting the project and hosting costs
- Honest, upfront communication builds trust

### Mobile Responsiveness

All pages must be fully responsive:
- Single column layouts on mobile (< 768px)
- Touch-friendly button sizes (min 44px)
- Readable font sizes (min 16px to prevent zoom)
- Proper viewport meta tags
- Test on small screens regularly

## Development Workflow

### Adding New Pages

1. Create controller action
2. Create Phlex view in `app/views/[controller]/[action].rb`
3. Inherit from `Views::Base`
4. Create dedicated CSS file if needed
5. Add stylesheet to layout if created
6. Add route in `config/routes.rb`

### Styling Guidelines

1. Use existing color variables from `flash.css`
2. Follow the offset shadow pattern for cards
3. Use 3-4px borders, never 1px
4. No rounded corners (border-radius: 0)
5. Add striped accents for visual interest
6. Include hover and active states
7. Mobile breakpoints at 768px and 1024px
8. Test with real content, not lorem ipsum
9. **Button-styled links must include `:visited` in their selector** - The global `a:visited` rule in `application.css` overrides text color on visited links. Any `<a>` styled as a button needs `.btn-foo, .btn-foo:visited { color: ...; }` to prevent low-contrast text after the link has been visited.

### UI/UX Testing Checklist

Manual testing checklist for new features:

- [ ] Works on mobile (< 768px width)
- [ ] Works on tablet (768-1024px)
- [ ] Keyboard navigation works
- [ ] Focus states visible
- [ ] Animations respect prefers-reduced-motion
- [ ] Colors have sufficient contrast
- [ ] Works with long content/names
- [ ] Empty states handled gracefully
- [ ] Automated tests written (see Testing section above)

## Contact & Support

- Support email: support+flash@boon.gl
- GitHub: https://github.com/mockdeep/flash

## Future Considerations

Things to keep in mind for future development:

1. **Subscription Features** - If adding paid features, update subscription messaging
2. **Catalog Enhancements** - search/filter, categories, self-serve (non-admin) publishing
3. **Mobile App** - Progressive Web App (a manifest and service worker are already served at `/manifest` and `/service-worker.js`; the worker is registered for logged-in users, demo guests included, where `config.x.service_worker` is on, everywhere but tests (specs turn it on with `with_service_worker`), and caches assets, shows an offline page and shows push notifications but caches no pages)
4. **Bulk Operations** - Edit/delete multiple cards at once
5. **Study Statistics** - More detailed progress tracking and visualizations
6. **Accessibility** - Continue improving screen reader support
7. **Internationalization** - Multi-language support for UI (not just study content)
8. **Language skill tabs** - The decks index groups by language; once writing decks exist, a language section will tab its decks by skill (Reading / Writing)

## Resources

- Phlex Documentation: https://www.phlex.fun/
- Rails Guides: https://guides.rubyonrails.org/
- Creem Docs: https://docs.creem.io/
