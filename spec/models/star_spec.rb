# frozen_string_literal: true

require "rails_helper"

RSpec.describe Star do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:headword) }

  it do
    expect(build(:star))
      .to validate_inclusion_of(:language).in_array(WordList::LANGUAGES.keys)
  end

  it do
    create(:star, language: "pt", headword: "flor")

    expect(build(:star))
      .to validate_uniqueness_of(:headword).scoped_to(:user_id, :language)
  end

  it "is removed with its user" do
    star = create(:star)

    expect { star.user.destroy! }.to delete_record(star)
  end
end
