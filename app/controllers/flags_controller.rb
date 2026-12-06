# frozen_string_literal: true

# A learner's flags: sent from an answered card or a Read-tab word, listed
# per language at /<section>/flags, and withdrawn from the card or the list.
class FlagsController < ApplicationController
  LOOKUP_ID = /\Alookup-\d+\z/
  THANKS = "Thanks! We'll review it. You'll see the outcome on your " \
           "flagged words page."

  def index
    anchor = params.expect(:section)
    section =
      DeckSection.open_to(current_user)
        .find { it.language && it.anchor == anchor } ||
      raise(ActiveRecord::RecordNotFound)

    flags = current_user.flags.where(language: section.language).in_page_order
    render(Views::Flags::Index.new(section:, flags:))
  end

  def create
    params[:card_id] ? flag_card : flag_word
  end

  # From the card, its flag swaps back; from the list, the list reloads.
  def destroy
    flag = current_user.flags.unresolved.find(params.expect(:id))
    flag.destroy!
    return render_card_flag if params[:card_id]

    anchor = WordList::LANGUAGES[flag.language].parameterize
    redirect_to(section_flags_path(anchor))
  end

  private

  def deck
    @deck ||=
      ReadingDeck.where(user: current_user).find(params.expect(:deck_id))
  end

  def card = @card ||= deck.card(params.expect(:card_id))

  # A blank note reaches the model, which says why it won't do.
  def note = params[:note].to_s

  # What the card showed when it was flagged, which its flag form carries.
  def answers
    return {} unless params.key?(:answers)

    params.expect(answers: [:correct, :chosen, :typed, { options: [] }]).to_h
  end

  def flag_card
    flag = Flag.for_card(card, user: current_user, note:, answers:)
    render_card_flag(status: flag.save ? :ok : :unprocessable_content)
  end

  def render_card_flag(status: :ok)
    flag = Flag.open_for_card(current_user, card)
    view = Components::CardFlag.new(deck:, card:, flag:, answers:)
    render(
      turbo_stream: turbo_stream.replace(Components::CardFlag::ID, view),
      status:,
    )
  end

  # The sentence must be one of the deck's text's.
  def flag_word
    lookup_id = params.expect(:lookup)
    raise(ActionController::BadRequest) unless LOOKUP_ID.match?(lookup_id)

    flag = word_flag
    saved = flag.save
    message = word_message(flag, saved)
    form = Components::LookupFlag.form(deck:, lookup_id:, flag:, message:)
    render(
      turbo_stream: turbo_stream.replace(form.id, form),
      status: saved ? :ok : :unprocessable_content,
    )
  end

  def word_flag
    sentence = SnippetSentence.where(source: deck.source)
      .find(params.expect(:sentence_id))
    index = Integer(params.expect(:token_index), 10)
    Flag.for_token(user: current_user, sentence:, index:, note:)
  end

  def word_message(flag, saved)
    return THANKS if saved

    flag.errors.full_messages.to_sentence
  end
end
