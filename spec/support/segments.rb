# frozen_string_literal: true

# Every example keeps the segmentations it asks for in a folder of its own
# process, emptied after it, so none reaches the developer's own.
RSpec.configure do |config|
  segments_dir = Rails.root.join("tmp/spec/segments-store-#{Process.pid}")

  config.before { stub_const("Segments::DIR", segments_dir) }
  config.after { FileUtils.rm_rf(segments_dir) }
end
