# frozen_string_literal: true

module Demo
  module CreateGuestUser
    class << self
      # A word list (a source's, or one started from the reading map) gets
      # a deck over it; any other deck is copied.
      def call(time_zone:, deck: nil, word_list: nil)
        guest = build_guest(time_zone)

        ActiveRecord::Base.transaction do
          guest.save!
          Result.new(user: guest, deck: deck_for(guest, deck:, word_list:))
        end
      end

      private

      def build_guest(time_zone)
        id = SecureRandom.hex(8)
        User.new(
          role: "guest",
          username: "guest_#{id}",
          email: "guest_#{id}@localhost",
          password: SecureRandom.hex,
          time_zone:,
        )
      end

      def deck_for(guest, deck:, word_list:)
        return guest.reading_deck_over(word_list) if word_list

        Catalog::CopyDeck.call(user: guest, deck:).record
      end
    end

    Result = Data.define(:user, :deck)
  end
end
