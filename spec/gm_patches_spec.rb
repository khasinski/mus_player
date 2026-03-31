# frozen_string_literal: true

require_relative 'spec_helper'

RSpec.describe MusPlayer::GMPatches do
  describe '.get' do
    it 'returns a patch for known programs' do
      [0, 16, 24, 29, 30, 32, 48, 56, 80].each do |prog|
        patch = described_class.get(prog)
        expect(patch).to be_a(Hash), "No patch for program #{prog}"
        expect(patch).to have_key(:attack)
        expect(patch).to have_key(:decay)
        expect(patch).to have_key(:sustain)
        expect(patch).to have_key(:release)
        expect(patch).to have_key(:mod_idx)
      end
    end

    it 'returns DEFAULT for unknown programs' do
      patch = described_class.get(999)
      expect(patch).to eq(MusPlayer::GMPatches::DEFAULT)
    end

    it 'has distortion guitar patch 29 (used heavily in DOOM)' do
      patch = described_class.get(29)
      expect(patch[:mod_idx]).to be > 2.0  # High distortion
    end

    it 'all patches have valid ADSR values' do
      MusPlayer::GMPatches::PATCHES.each do |prog, patch|
        expect(patch[:attack]).to be >= 0, "Program #{prog} invalid attack"
        expect(patch[:decay]).to be > 0, "Program #{prog} invalid decay"
        expect(patch[:sustain]).to be_between(0.0, 1.0), "Program #{prog} invalid sustain"
        expect(patch[:release]).to be > 0, "Program #{prog} invalid release"
      end
    end
  end

  describe '.percussion' do
    it 'returns definitions for standard drum kit notes' do
      [35, 36, 38, 42, 46, 49, 51].each do |note|
        perc = described_class.percussion(note)
        expect(perc).not_to be_nil, "No percussion for note #{note}"
        expect(perc).to have_key(:freq)
        expect(perc).to have_key(:decay)
      end
    end

    it 'returns nil for non-percussion notes' do
      expect(described_class.percussion(60)).to be_nil
    end

    it 'bass drum has low frequency' do
      bass = described_class.percussion(36)
      expect(bass[:freq]).to be < 100
    end

    it 'hi-hat has high frequency' do
      hihat = described_class.percussion(42)
      expect(hihat[:freq]).to be > 500
    end
  end
end
