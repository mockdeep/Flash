# frozen_string_literal: true

module Backbones
  # How much of a level's word list each version of a backbone uses, as
  # lines to print: the words each version writes, what each loses and
  # gains against the version above, then the same by the list's
  # categories. A word counts as used when a text writes it, its base form
  # or another headword for it, as the check counts words.
  module Coverage
    NONE = "(none)"

    def self.call(name, code)
      backbone = Backbone.find(name)
      level = backbone.level(code)
      listed = listed(level)
      used = used(backbone, listed)

      [
        "#{level.list}: #{listed.size} words",
        *version_lines(used, listed.size),
        "",
        *category_lines(used, listed),
      ]
    end

    # The list's words in lower case, each with its category.
    def self.listed(level)
      SenseMembership.joins(:word_list, sense: :entry)
        .where(word_lists: { name: level.list })
        .pluck(Arel.sql("LOWER(entries.headword)"), :category)
        .to_h { |headword, category| [headword, category || NONE] }
    end

    # Each version with any text written, and the listed words it uses.
    def self.used(backbone, listed)
      backbone.versions.filter_map do |version|
        text = text(backbone, version)
        next if text.empty?

        forms = forms(backbone, text)
        [version, listed.keys.select { forms.include?(it) }.to_set]
      end
    end

    def self.text(backbone, version)
      paths = backbone.chapters.map { backbone.path(version, it) }
      paths.select(&:exist?).map(&:read).join("\n")
    end

    def self.forms(backbone, text)
      language = backbone.language
      occurrences = Check.occurrences(text, Language.for(language))
      words = Lemmas.in(language).for(occurrences)
      words.flat_map { [it.form.downcase, *it.lemmas, *it.alternatives] }.to_set
    end

    def self.version_lines(used, total)
      [nil, *used].each_cons(2).map do |above, (version, words)|
        share = "#{words.size} (#{(words.size * 100.0 / total).round}%)"
        "  #{version.ljust(10)} #{share}#{change(above&.last, words)}"
      end
    end

    def self.change(above, words)
      return "" unless above

      "  lost #{(above - words).size}, gained #{(words - above).size}"
    end

    def self.category_lines(used, listed)
      header = ["category".ljust(24), *used.map { it.first.rjust(9) }].join
      rows = listed.keys.group_by { listed[it] }.sort_by { -it.last.size }

      [header, *rows.map { |category, words| row(category, words, used) }]
    end

    def self.row(category, words, used)
      counts = used.map { |_, set| words.count { set.include?(it) } }
      "#{category.ljust(24)}#{counts.map { it.to_s.rjust(9) }.join} " \
        "of #{words.size}"
    end
  end
end
