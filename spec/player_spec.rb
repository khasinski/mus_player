# frozen_string_literal: true

require_relative 'spec_helper'

RSpec.describe MusPlayer::Player do
  describe '#render' do
    it 'produces WAV data from MUS binary' do
      skip_without_wad
      data = read_wad_lump(wad_path, 'D_INTROA')
      player = described_class.new
      wav = player.render(data)

      expect(wav[0, 4]).to eq('RIFF')
      expect(wav[8, 4]).to eq('WAVE')
      expect(wav.size).to be > 1000

      player.cleanup
    end
  end

  describe '#cleanup' do
    it 'removes temp directory' do
      player = described_class.new
      temp_dir = player.instance_variable_get(:@temp_dir)
      expect(Dir.exist?(temp_dir)).to be true

      player.cleanup
      expect(Dir.exist?(temp_dir)).to be false
    end
  end
end
