# frozen_string_literal: true

module Flags
  # A language's fetched flags on disk: the flagged words, each with its
  # flags, a flag's `resolution` blank until review writes one.
  class Sheet
    attr_reader :path

    def initialize(path)
      @path = Pathname(path)
      @words = @path.exist? ? JSON.parse(@path.read)["words"] : []
    end

    def flags = @words.flat_map { it["flags"] }

    def resolved = flags.select { it["resolution"].present? }

    # Production's rows, a word's flags together (by entry, or once the
    # entry is gone, by the term it was flagged as), keeping each resolution
    # written for a flag still open.
    def replace(rows)
      resolutions = flags.to_h { [it["id"], it["resolution"]] }
      groups = rows.group_by { it.values_at("entry_id", "term") }
      @words = groups.map { |_, group| word(group, resolutions) }
      self
    end

    def words = @words.size

    # Takes out every flag that has a resolution; the file goes with its
    # last flag.
    def drop_resolved
      @words.each { |word| word["flags"] -= resolved }
      @words.reject! { it["flags"].empty? }
      self
    end

    def write
      return FileUtils.rm_f(path) if @words.empty?

      path.dirname.mkpath
      path.write(JSON.pretty_generate("words" => @words))
    end

    private

    def word(rows, resolutions)
      first = rows.first
      {
        "entry_id" => first["entry_id"],
        "term" => first["term"],
        "reading" => first["reading"],
        "flags" => rows.map { flag(it, resolutions) },
      }
    end

    def flag(row, resolutions)
      row.except("entry_id", "term", "reading")
        .merge("resolution" => resolutions[row["id"]])
    end
  end
end
