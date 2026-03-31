# frozen_string_literal: true

require_relative 'spec_helper'

RSpec.describe MusPlayer::Renderer do
  describe '#render_wav' do
    it 'produces valid WAV header' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::NOTE_ON, 0, 60, 100),
        MusPlayer::MidiEvent.new(140, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      renderer = described_class.new(events)
      wav = renderer.render_wav

      expect(wav[0, 4]).to eq('RIFF')
      expect(wav[8, 4]).to eq('WAVE')
      expect(wav[12, 4]).to eq('fmt ')
    end

    it 'uses 22050 Hz mono 16-bit PCM' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      renderer = described_class.new(events)
      wav = renderer.render_wav

      fmt_size = wav[16, 4].unpack1('V')
      expect(fmt_size).to eq(16)

      format = wav[20, 2].unpack1('v')
      channels = wav[22, 2].unpack1('v')
      sample_rate = wav[24, 4].unpack1('V')
      bits = wav[34, 2].unpack1('v')

      expect(format).to eq(1)       # PCM
      expect(channels).to eq(1)     # Mono
      expect(sample_rate).to eq(22050)
      expect(bits).to eq(16)
    end

    it 'includes data chunk' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      renderer = described_class.new(events)
      wav = renderer.render_wav

      expect(wav[36, 4]).to eq('data')
    end

    it 'produces non-silent audio for note events' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::PROGRAM_CHANGE, 0, 0, 0),
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::NOTE_ON, 0, 60, 100),
        MusPlayer::MidiEvent.new(70, MusPlayer::MidiEventType::NOTE_OFF, 0, 60, 0),
        MusPlayer::MidiEvent.new(140, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      renderer = described_class.new(events)
      wav = renderer.render_wav

      # Extract PCM samples from data chunk
      data_size = wav[40, 4].unpack1('V')
      pcm_data = wav[44, data_size]
      samples = pcm_data.unpack('s<*')

      # Should have non-zero samples (not silence)
      max_abs = samples.map(&:abs).max
      expect(max_abs).to be > 100, "Audio is silent (max amplitude: #{max_abs})"
    end

    it 'produces silence for empty events' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      renderer = described_class.new(events)
      wav = renderer.render_wav

      data_size = wav[40, 4].unpack1('V')
      pcm_data = wav[44, data_size]
      samples = pcm_data.unpack('s<*')
      max_abs = samples.map(&:abs).max
      expect(max_abs).to eq(0)
    end

    it 'duration matches event timing' do
      # 280 ticks at 140 Hz = 2 seconds + 2s padding = 4 seconds
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::NOTE_ON, 0, 60, 100),
        MusPlayer::MidiEvent.new(280, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      renderer = described_class.new(events)
      wav = renderer.render_wav

      data_size = wav[40, 4].unpack1('V')
      duration = data_size.to_f / (22050 * 2)  # 16-bit mono = 2 bytes/sample
      expect(duration).to be_within(0.5).of(4.0)
    end

    it 'handles percussion (channel 9)' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::NOTE_ON, 9, 36, 100),  # Bass drum
        MusPlayer::MidiEvent.new(70, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      renderer = described_class.new(events)
      wav = renderer.render_wav

      data_size = wav[40, 4].unpack1('V')
      pcm_data = wav[44, data_size]
      samples = pcm_data.unpack('s<*')
      max_abs = samples.map(&:abs).max
      expect(max_abs).to be > 50
    end

    it 'respects note off (releases voice)' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::NOTE_ON, 0, 60, 100),
        MusPlayer::MidiEvent.new(10, MusPlayer::MidiEventType::NOTE_OFF, 0, 60, 0),
        MusPlayer::MidiEvent.new(280, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      renderer = described_class.new(events)
      wav = renderer.render_wav

      data_size = wav[40, 4].unpack1('V')
      pcm_data = wav[44, data_size]
      samples = pcm_data.unpack('s<*')

      # After release + decay, late samples should be near-silent
      late_samples = samples[-1000..]
      late_max = late_samples.map(&:abs).max
      expect(late_max).to be < 100, "Audio not decaying after note off"
    end

    context 'with real WAD data' do
      it 'renders D_INTROA to playable WAV' do
        skip_without_wad
        data = read_wad_lump(wad_path, 'D_INTROA')
        events = MusPlayer::MusParser.parse(data)
        renderer = described_class.new(events)
        wav = renderer.render_wav

        expect(wav[0, 4]).to eq('RIFF')
        expect(wav.size).to be > 1000

        data_size = wav[40, 4].unpack1('V')
        pcm_data = wav[44, data_size]
        samples = pcm_data.unpack('s<*')
        max_abs = samples.map(&:abs).max
        expect(max_abs).to be > 500, "Rendered audio is too quiet"
      end
    end
  end
end
