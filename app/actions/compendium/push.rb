# frozen_string_literal: true

module Compendium
  # Checks that a push is safe, then applies a snapshot of `local` to
  # `remote`. Raises Refused, before writing anything, when a guard fails. It
  # runs no transaction of its own: the caller commits or rolls back.
  module Push
    def self.call(local:, remote:, dir:, baseline:, username:)
      none_in_progress!
      same_migrations!(local, remote)
      owner_id = owner_id!(remote, username)
      unchanged!(remote, Snapshot.new(dir.join("production")), baseline)

      snapshot = Export.call(local, Snapshot.new(dir.join("local")))
      Apply.call(remote, snapshot, owner_id:)
    end

    # A snippet nobody has started travels as it is; one partway through
    # processing or review would carry unreviewed senses with it, and so
    # would a source's front matter. Its sentences are checked as well as
    # its status, in case a step left the status behind.
    def self.none_in_progress!
      started = Snippet.where(status: ["processing", "review"])
      unfinished = SnippetSentence.all.group_by { it.snippet || it.source }
        .select { |_, sentences| in_progress?(sentences) }.keys
      titles = [*started, *unfinished].map(&:title).uniq
      return if titles.empty?

      raise(Refused, "Snippets in progress: #{titles.join(", ")}")
    end

    def self.in_progress?(sentences)
      statuses = sentences.map(&:status).uniq
      statuses.many? || statuses.include?(:in_progress)
    end

    def self.same_migrations!(local, remote)
      return if migrations(local) == migrations(remote)

      raise(Refused, "Local and production migrations differ")
    end

    def self.migrations(connection)
      connection.exec("SELECT version FROM schema_migrations ORDER BY version")
        .column_values(0)
    end

    def self.owner_id!(remote, username)
      raise(Refused, "Set COMPENDIUM_USERNAME in .env.local") if username.blank?

      result = remote.exec_params(<<~SQL.squish, [username])
        SELECT id FROM users WHERE username = $1 AND role = 'admin'
      SQL
      return Integer(result.getvalue(0, 0)) if result.ntuples == 1

      raise(Refused, "No admin named #{username} in production")
    end

    # Compares only the columns the checksum covers, so a migration adding a
    # column or table doesn't read as production having changed.
    def self.unchanged!(remote, snapshot, baseline)
      export = Export.call(remote, snapshot, only: baseline.columns)
      return if export.checksum == baseline.checksum

      raise(Refused, "Production changed since the last pull; pull again")
    end
  end
end
