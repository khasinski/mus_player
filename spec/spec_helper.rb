# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'mus_player'

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.order = :random
  Kernel.srand config.seed
end

# Path to doom1.wad for integration tests
def wad_path
  path = ENV['DOOM_WAD'] || File.join(__dir__, '..', '..', 'doom', 'doom1.wad')
  path if File.exist?(path)
end

def skip_without_wad
  skip 'doom1.wad not found (set DOOM_WAD env var)' unless wad_path
end

# Read a lump from a WAD file (minimal reader, no dependency on doom gem)
def read_wad_lump(path, lump_name)
  File.open(path, 'rb') do |f|
    f.read(4) # type
    num_lumps = f.read(4).unpack1('V')
    dir_offset = f.read(4).unpack1('V')
    f.seek(dir_offset)
    num_lumps.times do
      entry = f.read(16)
      offset = entry[0, 4].unpack1('V')
      size = entry[4, 4].unpack1('V')
      name = entry[8, 8].unpack1('A8')
      if name == lump_name
        f.seek(offset)
        return f.read(size)
      end
    end
  end
  nil
end
