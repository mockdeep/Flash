# frozen_string_literal: true

require "rails_helper"

RSpec.describe Flags::Resolve do
  def connect
    ->(&block) { block.call(ActiveRecord::Base.connection.raw_connection) }
  end

  # A fetched file with the flag given a resolution.
  def sheet_for(flag, resolution: "Split in two")
    path = Pathname(Dir.mktmpdir).join("zh.json")
    row = { "id" => flag.id, "entry_id" => flag.entry_id, "term" => flag.term }
    sheet = Flags::Sheet.new(path).replace([row])
    sheet.flags.each { it["resolution"] = resolution }
    sheet.write
    path
  end

  # The local compendium as the last pull left it, so nothing is unpushed.
  def pulled
    snapshot = Compendium::Export.call(
      ActiveRecord::Base.connection.raw_connection,
      Compendium::Snapshot.new(Dir.mktmpdir),
    )
    ActiveRecord::Base.connection_pool.internal_metadata[Compendium::CHECKSUM] =
      snapshot.checksum
  end

  def resolve(path, mode = "commit")
    described_class.call(
      path,
      mode,
      connect:,
      snapshots: Pathname(Dir.mktmpdir),
    )
  end

  it "marks a flag with a resolution resolved" do
    flag = create(:flag)
    path = sheet_for(flag)
    pulled

    resolve(path)

    expect(flag.reload).to be_resolved
  end

  it "saves the resolution" do
    flag = create(:flag)
    path = sheet_for(flag, resolution: " Split in two ")
    pulled

    resolve(path)

    expect(flag.reload.resolution).to eq("Split in two")
  end

  it "takes resolved flags out of the file" do
    path = sheet_for(create(:flag))
    pulled

    resolve(path)

    expect(path).not_to exist
  end

  it "leaves a flag without a resolution open" do
    flag = create(:flag)
    path = sheet_for(flag, resolution: "")
    pulled

    expect(resolve(path)).to eq(["Nothing to resolve in #{path}"])
  end

  it "rolls back a dry run" do
    flag = create(:flag)
    path = sheet_for(flag)
    pulled

    resolve(path, nil)

    expect(flag.reload).not_to be_resolved
  end

  it "keeps the file on a dry run" do
    path = sheet_for(create(:flag))
    pulled

    resolve(path, nil)

    expect(path).to exist
  end

  it "says a dry run rolled back" do
    path = sheet_for(create(:flag))
    pulled

    expect(resolve(path, nil)).to include(described_class::DRY_RUN)
  end

  it "counts a flag no longer open" do
    flag = create(:flag)
    path = sheet_for(flag)
    flag.destroy!
    pulled

    expect(resolve(path)).to include("1 no longer open (withdrawn or resolved)")
  end

  it "refuses while the local compendium has unpushed changes" do
    path = sheet_for(create(:flag))

    expect { resolve(path) }.to raise_error(Compendium::Refused, /unpushed/)
  end
end
