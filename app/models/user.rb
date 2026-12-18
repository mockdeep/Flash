# frozen_string_literal: true

class User < ApplicationRecord
  EMAIL_REGEXP = URI::MailTo::EMAIL_REGEXP.freeze
  ROLES = ["user", "admin", "guest"].freeze

  has_secure_password

  VALID_TIME_ZONES = TZInfo::Timezone.all_identifiers.freeze

  attribute(:study_goal, :integer, default: 50)

  normalizes :email, with: ->(email) { email.to_s.strip.downcase }
  normalizes :username, with: ->(username) { username.to_s.strip }

  validates :role, inclusion: { in: ROLES }
  validates :email, presence: true, format: EMAIL_REGEXP, uniqueness: true
  validates :username,
            presence: true,
            uniqueness: true,
            format: { with: /\A[a-zA-Z0-9_.]+\z/ }
  validates :study_goal,
            numericality: { greater_than_or_equal_to: 1, only_integer: true }
  validates :time_zone, inclusion: { in: VALID_TIME_ZONES }

  has_many :decks, dependent: :destroy
  has_many :word_lists, dependent: :destroy
  has_many :sources, through: :word_lists
  has_many :push_subscriptions, dependent: :delete_all
  has_many :sense_distractors, dependent: :delete_all
  has_many :skill_scores, dependent: :delete_all
  has_many :source_readers, dependent: :delete_all
  has_many :reading_places, dependent: :delete_all
  has_many :stars, dependent: :delete_all
  has_many :flags, dependent: :delete_all
  has_one :subscription, dependent: :destroy

  def self.find_by(args)
    super || NullUser.new
  end

  def self.find_by!(args)
    super.presence || raise(ActiveRecord::RecordNotFound)
  end

  def logged_in?
    true
  end

  def admin?
    role == "admin"
  end

  def guest?
    role == "guest"
  end

  def member? = !guest?

  # The deck Next Deck opens: the pick of the section the deck just
  # studied is in, then of each section after it in turn, round to the
  # start.
  def next_unmet_deck(after: nil)
    sections = DeckSection.for(decks)
    current = sections.index { it.holds?(after) } || 0

    sections.rotate(current).lazy.filter_map(&:first_unmet).first
  end

  # This user's deck over a list, made if need be.
  def reading_deck_over(word_list)
    decks.create_with(distractor_pool: "category", study_goal:)
      .find_or_create_by!(type: "ReadingDeck", word_list:)
  end

  # This user's deck for a catalog or shared deck: the deck itself, a copy of
  # a Basic or Music deck, or any deck over a language deck's word_list.
  def deck_for(deck)
    matches =
      if deck.flat_cards?
        decks.where(source_deck: deck)
      else
        decks.where(word_list: deck.word_list, type: deck.type)
      end
    decks.where(id: deck.id).or(matches).first
  end

  def supporter?
    subscription&.active? || false
  end

  # Sends a push notification to each device the user turned notifications on
  # for and is the active account on. `path` is the page to open when the
  # notification is clicked.
  def notify(title:, body:, path:)
    push_subscriptions.active.each do |subscription|
      PushNotificationJob.perform_later(subscription, title:, body:, path:)
    end
  end
end
