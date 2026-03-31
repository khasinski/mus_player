# frozen_string_literal: true

require_relative 'spec_helper'

RSpec.describe MusPlayer::FMSynth do
  describe '.note_freq' do
    it 'returns 440 Hz for A4 (MIDI note 69)' do
      expect(described_class.note_freq(69)).to be_within(0.01).of(440.0)
    end

    it 'returns 261.6 Hz for middle C (MIDI note 60)' do
      expect(described_class.note_freq(60)).to be_within(0.5).of(261.6)
    end

    it 'doubles frequency per octave' do
      expect(described_class.note_freq(81)).to be_within(0.1).of(described_class.note_freq(69) * 2)
    end

    it 'halves frequency per octave down' do
      expect(described_class.note_freq(57)).to be_within(0.1).of(described_class.note_freq(69) / 2)
    end
  end

  describe MusPlayer::FMSynth::Voice do
    let(:patch) do
      { algo: :fm, ratio: 1.0, mod_idx: 1.0,
        attack: 0.01, decay: 0.1, sustain: 0.5, release: 0.1,
        waveform: :sine }
    end

    it 'produces non-zero samples' do
      voice = described_class.new(440.0, 100, patch)
      dt = 1.0 / 22050
      samples = 100.times.map { voice.sample(dt) }
      expect(samples.map(&:abs).max).to be > 0.01
    end

    it 'starts silent then ramps up (attack phase)' do
      voice = described_class.new(440.0, 127, patch)
      dt = 1.0 / 22050
      early = 10.times.map { voice.sample(dt).abs }.max
      50.times { voice.sample(dt) }
      later = 10.times.map { voice.sample(dt).abs }.max
      expect(later).to be > early
    end

    it 'decays to silence after release' do
      voice = described_class.new(440.0, 100, patch)
      dt = 1.0 / 22050
      500.times { voice.sample(dt) }  # Play for a bit
      voice.release!
      3000.times { voice.sample(dt) } # Let it decay
      expect(voice.done).to be true
    end

    it 'marks done after release completes' do
      voice = described_class.new(440.0, 100, patch)
      dt = 1.0 / 22050
      100.times { voice.sample(dt) }
      voice.release!
      5000.times { voice.sample(dt) }
      expect(voice.done).to be true
    end

    it 'respects velocity (louder with higher velocity)' do
      quiet = described_class.new(440.0, 30, patch)
      loud = described_class.new(440.0, 127, patch)
      dt = 1.0 / 22050

      quiet_samples = 200.times.map { quiet.sample(dt).abs }
      loud_samples = 200.times.map { loud.sample(dt).abs }

      expect(loud_samples.max).to be > quiet_samples.max
    end
  end

  describe MusPlayer::FMSynth::PercVoice do
    it 'produces sound for bass drum' do
      perc = { freq: 60, decay: 0.25, mod_idx: 10.0, ratio: 0.5 }
      voice = described_class.new(perc, 100)
      dt = 1.0 / 22050
      samples = 200.times.map { voice.sample(dt) }
      expect(samples.map(&:abs).max).to be > 0.01
    end

    it 'decays quickly (no sustain)' do
      perc = { freq: 200, decay: 0.05, mod_idx: 5.0, ratio: 2.0 }
      voice = described_class.new(perc, 100)
      dt = 1.0 / 22050
      # decay(0.05s) + release(0.01s) = 0.06s * 22050 = 1323 samples minimum
      # Give extra margin for envelope timing
      10000.times { voice.sample(dt) }
      expect(voice.done).to be true
    end
  end
end
