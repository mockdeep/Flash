# frozen_string_literal: true

require "open3"

module Compendium
  # A connection to production's database for the local tools. Its URL is
  # fetched fresh every run from Heroku's config, so it's never written
  # down. Closing the connection rolls back anything left uncommitted.
  module Production
    class Unreachable < StandardError; end

    def self.connect(heroku: "heroku")
      url, status = Open3.capture2(
        heroku, "config:get", "DATABASE_URL", "--app", "flash"
      )
      unless status.success?
        raise(Unreachable, "Could not fetch production's DATABASE_URL")
      end

      remote = PG.connect(url.strip)
      yield(remote)
    ensure
      remote&.close
    end
  end
end
