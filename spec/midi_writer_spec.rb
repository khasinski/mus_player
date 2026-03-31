# frozen_string_literal: true

require_relative 'spec_helper'

# Specs for the MIDI writer that converts parsed MUS events to standard MIDI.
# This is the target implementation for proper music playback.
RSpec.describe 'MidiWriter (target implementation)' do
  # The MidiWriter should take an array of MidiEvents and produce a
  # valid Standard MIDI File (SMF) that can be played by any MIDI player.

  describe '.write' do
    it 'produces valid MIDI header' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      expect(midi[0, 4]).to eq('MThd')
      expect(midi[4, 4].unpack1('N')).to eq(6)  # Header length always 6
    end

    it 'uses format 0 (single track)' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      format = midi[8, 2].unpack1('n')
      tracks = midi[10, 2].unpack1('n')
      expect(format).to eq(0)
      expect(tracks).to eq(1)
    end

    it 'sets ticks per quarter note to 70 (DOOM default)' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      tpq = midi[12, 2].unpack1('n')
      expect(tpq).to eq(70)
    end

    it 'includes a track chunk' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      # Track chunk starts at byte 14
      expect(midi[14, 4]).to eq('MTrk')
    end

    it 'sets tempo to 140 BPM (DOOM MUS playback rate)' do
      # 140 BPM = 60_000_000 / 140 = 428571 microseconds per beat
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      # Find tempo meta event (FF 51 03 xx xx xx)
      track_start = 22  # After MThd(14) + MTrk(4) + length(4)
      # First event should be delta=0 then tempo
      expect(midi[track_start, 1].unpack1('C')).to eq(0)  # delta = 0
      expect(midi[track_start + 1, 3].unpack1('C*')).to eq([0xFF, 0x51, 0x03])
    end

    it 'writes note on events' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::NOTE_ON, 0, 60, 100),
        MusPlayer::MidiEvent.new(10, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      # Should contain 0x90 (note on, channel 0), 60, 100
      expect(midi).to include([0x90, 60, 100].pack('CCC'))
    end

    it 'writes note off events' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::NOTE_ON, 0, 60, 100),
        MusPlayer::MidiEvent.new(10, MusPlayer::MidiEventType::NOTE_OFF, 0, 60, 0),
        MusPlayer::MidiEvent.new(10, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      expect(midi).to include([0x80, 60, 0].pack('CCC'))
    end

    it 'writes program change events' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::PROGRAM_CHANGE, 2, 30, 0),
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      # Program change on channel 2: 0xC2, 30
      expect(midi).to include([0xC2, 30].pack('CC'))
    end

    it 'writes controller events' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::CONTROLLER, 0, 7, 100),
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      # Controller on channel 0: 0xB0, 7 (volume), 100
      expect(midi).to include([0xB0, 7, 100].pack('CCC'))
    end

    it 'writes pitch bend events' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::PITCH_BEND, 1, 8192, 0),
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      # Pitch bend: 0xE1, LSB, MSB
      lsb = 8192 & 0x7F
      msb = (8192 >> 7) & 0x7F
      expect(midi).to include([0xE1, lsb, msb].pack('CCC'))
    end

    it 'encodes delta times as MIDI VLQ' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::NOTE_ON, 0, 60, 100),
        MusPlayer::MidiEvent.new(200, MusPlayer::MidiEventType::NOTE_OFF, 0, 60, 0),
        MusPlayer::MidiEvent.new(200, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      # Delta of 200 = VLQ [0x81, 0x48]
      expect(midi).to include([0x81, 0x48].pack('CC'))
    end

    it 'ends track with FF 2F 00' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      expect(midi).to end_with([0xFF, 0x2F, 0x00].pack('CCC'))
    end

    it 'produces correct track length' do
      events = [
        MusPlayer::MidiEvent.new(0, MusPlayer::MidiEventType::NOTE_ON, 0, 60, 100),
        MusPlayer::MidiEvent.new(10, MusPlayer::MidiEventType::NOTE_OFF, 0, 60, 0),
        MusPlayer::MidiEvent.new(10, MusPlayer::MidiEventType::END_TRACK, 0, 0, 0),
      ]
      pending 'MidiWriter not yet implemented'
      midi = MusPlayer::MidiWriter.write(events)

      track_len = midi[18, 4].unpack1('N')
      actual_track_data = midi[22..]
      expect(actual_track_data.size).to eq(track_len)
    end
  end

  describe 'end-to-end: MUS -> MidiEvents -> MIDI' do
    it 'converts D_E1M1 to valid MIDI' do
      skip_without_wad
      pending 'MidiWriter not yet implemented'

      data = read_wad_lump(wad_path, 'D_E1M1')
      events = MusPlayer::MusParser.parse(data)
      midi = MusPlayer::MidiWriter.write(events)

      # Valid MIDI file
      expect(midi[0, 4]).to eq('MThd')
      expect(midi[14, 4]).to eq('MTrk')
      expect(midi).to end_with([0xFF, 0x2F, 0x00].pack('CCC'))

      # Reasonable size (original MUS is 17283 bytes, MIDI should be similar)
      expect(midi.size).to be_between(5_000, 50_000)
    end

    it 'converts all WAD music lumps to MIDI' do
      skip_without_wad
      pending 'MidiWriter not yet implemented'

      %w[D_E1M1 D_E1M2 D_E1M3 D_INTRO D_INTER].each do |lump|
        data = read_wad_lump(wad_path, lump)
        next unless data

        events = MusPlayer::MusParser.parse(data)
        midi = MusPlayer::MidiWriter.write(events)

        expect(midi[0, 4]).to eq('MThd'), "#{lump}: invalid MIDI header"
        expect(midi.size).to be > 100, "#{lump}: MIDI too small (#{midi.size} bytes)"
      end
    end
  end
end
