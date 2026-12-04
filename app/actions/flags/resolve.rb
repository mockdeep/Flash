# frozen_string_literal: true

module Flags
  # Marks resolved in production every flag in a fetched file that review
  # gave a resolution, with it, in one statement. Refused while the local
  # compendium has unpushed changes, so no flag reads as fixed before its
  # fix is live. A dry run unless the second argument is "commit"; a commit
  # takes those flags out of the file.
  module Resolve
    # One statement, so it all lands or none of it does.
    RESOLVE = <<~SQL.squish
      UPDATE flags SET resolved_at = now(), resolution = given.resolution,
        updated_at = now()
      FROM jsonb_to_recordset($1::jsonb) AS given(id bigint, resolution text)
      WHERE flags.id = given.id AND flags.resolved_at IS NULL
    SQL
    OPEN = <<~SQL.squish
      SELECT id FROM flags
      WHERE id IN (SELECT (jsonb_array_elements($1::jsonb) ->> 'id')::bigint)
        AND resolved_at IS NULL
    SQL
    UNPUSHED = "The local compendium has unpushed changes; push them first"
    DRY_RUN = "Dry run, nothing saved. Resolve with " \
              "call[Flags::Resolve,<path>,commit]"

    def self.call(
      path,
      mode = nil,
      connect: Compendium::Production.method(:connect),
      snapshots: Compendium::DIR
    )
      sheet = Sheet.new(path)
      flags = sheet.resolved
      return ["Nothing to resolve in #{path}"] if flags.empty?
      raise(Compendium::Refused, UNPUSHED) if unpushed?(snapshots)

      commit = mode == "commit"
      updated = connect.call { update(it, flags, commit) }
      sheet.drop_resolved.write if commit
      report(flags.size, updated, commit)
    end

    def self.unpushed?(snapshots)
      local = ActiveRecord::Base.connection.raw_connection
      checksum =
        ActiveRecord::Base.connection_pool.internal_metadata[Compendium::CHECKSUM]
      Compendium::Pull.unpushed?(local, Pathname(snapshots), checksum)
    end

    # How many were still open: resolved, or on a dry run, counted.
    def self.update(remote, flags, commit)
      given =
        flags.map do |flag|
          { id: flag["id"], resolution: flag["resolution"].strip }
        end
      result = remote.exec_params(commit ? RESOLVE : OPEN, [given.to_json])
      result.cmd_tuples
    end

    def self.report(count, updated, commit)
      closed = count - updated
      [
        "Resolved #{updated} of #{count} flags",
        (if closed.positive?
           "#{closed} no longer open (withdrawn or resolved)"
         end),
        (DRY_RUN unless commit),
      ].compact
    end

    private_class_method(:unpushed?, :update, :report)
  end
end
