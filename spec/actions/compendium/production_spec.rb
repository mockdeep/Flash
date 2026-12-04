# frozen_string_literal: true

require "rails_helper"

RSpec.describe Compendium::Production do
  # A stand-in for the heroku CLI that answers with the test database's
  # URL, or fails.
  def heroku(answer: test_conninfo)
    script = Pathname(Dir.mktmpdir).join("heroku")
    exit_code = answer ? 0 : 1
    script.write("#!/bin/sh\necho '#{answer}'\nexit #{exit_code}\n")
    script.chmod(0o755)
    script.to_s
  end

  # The test connection's own settings, which work wherever specs run.
  def test_conninfo
    settings = ActiveRecord::Base.connection.raw_connection.conninfo_hash
    settings.slice(:dbname, :host, :port, :user, :password)
      .compact_blank.map { |key, value| "#{key}=#{value}" }.join(" ")
  end

  it "connects to the database heroku names" do
    name = described_class.connect(heroku:, &:db)

    expect(name).to eq(ActiveRecord::Base.connection.current_database)
  end

  it "closes the connection afterwards" do
    remote = described_class.connect(heroku:) { it }

    expect(remote).to be_finished
  end

  it "refuses when heroku can't say" do
    expect { described_class.connect(heroku: heroku(answer: nil)) { nil } }
      .to raise_error(described_class::Unreachable)
  end
end
