# frozen_string_literal: true

module Helpers
  module CurriculumSenseHelpers
    # Another sense of a card's word, held by a curriculum list, which the
    # card takes in beside its list's own.
    def curriculum_sense(card, gloss, traditional: nil)
      entry = Sense.find(card.sense_ids.first).entry
      sense = create(:sense, entry:, gloss:, traditional:)
      word_list = create(:word_list, curriculum: true, language: entry.language)
      create(:sense_membership, word_list:, sense:)
      sense
    end
  end
end

RSpec.configure do |config|
  config.include(Helpers::CurriculumSenseHelpers)
end
