# frozen_string_literal: true

# The words of a text written without spaces, as the segmenter cuts its
# sentences, each asked once and kept in a file per language, so a backbone
# draft checked again after a revision asks only about the sentences it
# changed. Deleting the file has every sentence cut afresh.
class Segments
  DIR = Rails.root.join("tmp/segments")

  # A sentence of plain text, which takes its tokens as a saved one would.
  Sentence =
    Struct.new(:body, :language, :tokens) do
      def update!(tokens:) = self.tokens = tokens
    end

  def self.in(code)
    new(DIR.join("#{code}.json"), language: Language.for(code))
  end

  def initialize(path, language:)
    @path = path
    @language = language
    @known = File.exist?(path) ? JSON.parse(File.read(path)) : {}
  end

  # Each word with the sentence it is in, under the form it studies under.
  def occurrences(text)
    sentences = text.scan(@language.sentence).map(&:strip).compact_blank

    cut(sentences.uniq.reject { @known.key?(it) })
    sentences.flat_map { words(it) }
  end

  private

  # In batches the size the pipeline sends, each kept as it finishes, so a
  # run that stops loses only the batch in hand.
  def cut(bodies)
    bodies.each_slice(Snippets::Process::SEGMENT_BATCH) do |batch|
      sentences = batch.map { Sentence.new(it, @language) }
      Snippets::Segment.call(sentences)
      sentences.each { @known[it.body] = it.tokens }
      write
    end
  end

  def words(sentence)
    @known[sentence].filter_map do |token|
      next unless @language.word?(token["text"])

      [token.fetch("headword", token["text"]), sentence]
    end
  end

  def write
    FileUtils.mkdir_p(File.dirname(@path))
    File.write(@path, JSON.pretty_generate(@known.sort.to_h))
  end
end
