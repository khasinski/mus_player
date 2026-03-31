# frozen_string_literal: true

require_relative 'spec_helper'

RSpec.describe MusPlayer::MusParser do
  describe '.parse' do
    it 'rejects data too small for MUS header' do
      expect { described_class.parse("x" * 10) }.to raise_error(MusPlayer::Error, /Too small/)
    end

    it 'rejects non-MUS data' do
      expect { described_class.parse("NOTMUS" + "\x00" * 20) }.to raise_error(MusPlayer::Error, /Not a MUS/)
    end

    it 'accepts valid MUS magic' do
      # Minimal valid MUS: header + end event
      data = "MUS\x1a".b
      data << [0].pack('v')        # score_len
      data << [14].pack('v')       # score_start (right after header)
      data << [0].pack('v')        # channels
      data << [0].pack('v')        # secondary channels
      data << [0].pack('v')        # num_instruments
      data << [0x60].pack('C')     # END event (type 6, channel 0)

      events = described_class.parse(data)
      expect(events.last.type).to eq(MusPlayer::MidiEventType::END_TRACK)
    end

    it 'parses note on events' do
      data = build_mus_data([
        mus_event(1, 0, note: 60, velocity: 100),  # Play note 60
        mus_end,
      ])
      events = described_class.parse(data)
      note_on = events.find { |e| e.type == MusPlayer::MidiEventType::NOTE_ON }
      expect(note_on).not_to be_nil
      expect(note_on.data1).to eq(60)
      expect(note_on.data2).to eq(100)
    end

    it 'parses note off events' do
      data = build_mus_data([
        mus_event(1, 0, note: 60, velocity: 100),
        mus_event(0, 0, note: 60),  # Release
        mus_end,
      ])
      events = described_class.parse(data)
      note_off = events.find { |e| e.type == MusPlayer::MidiEventType::NOTE_OFF }
      expect(note_off).not_to be_nil
      expect(note_off.data1).to eq(60)
    end

    it 'parses controller events as program changes when ctrl=0' do
      data = build_mus_data([
        mus_ctrl(0, 0, ctrl: 0, value: 30),  # Program change to 30
        mus_end,
      ])
      events = described_class.parse(data)
      prog = events.find { |e| e.type == MusPlayer::MidiEventType::PROGRAM_CHANGE }
      expect(prog).not_to be_nil
      expect(prog.data1).to eq(30)
    end

    it 'parses volume controller' do
      data = build_mus_data([
        mus_ctrl(0, 0, ctrl: 3, value: 80),  # Volume = 80
        mus_end,
      ])
      events = described_class.parse(data)
      ctrl = events.find { |e| e.type == MusPlayer::MidiEventType::CONTROLLER }
      expect(ctrl).not_to be_nil
      expect(ctrl.data1).to eq(7)   # MIDI volume controller
      expect(ctrl.data2).to eq(80)
    end

    it 'parses pitch bend as single byte' do
      data = build_mus_data([
        mus_pitch(0, bend: 200),
        mus_end,
      ])
      events = described_class.parse(data)
      bend = events.find { |e| e.type == MusPlayer::MidiEventType::PITCH_BEND }
      expect(bend).not_to be_nil
      # 200/255 * 16383 = ~12849
      expect(bend.data1).to be_between(12800, 12900)
    end

    it 'accumulates tick delays correctly' do
      data = build_mus_data([
        mus_event(1, 0, note: 60, velocity: 100, last: true, delay: 10),
        mus_event(1, 0, note: 64, velocity: 100, last: true, delay: 20),
        mus_end,
      ])
      events = described_class.parse(data)
      notes = events.select { |e| e.type == MusPlayer::MidiEventType::NOTE_ON }
      expect(notes[0].tick).to eq(0)
      expect(notes[1].tick).to eq(10)
    end

    it 'maps MUS channel 15 to MIDI channel 9 (percussion)' do
      expect(described_class.midi_channel(15)).to eq(9)
    end

    it 'maps MUS channels 0-8 directly' do
      (0..8).each do |ch|
        expect(described_class.midi_channel(ch)).to eq(ch)
      end
    end

    it 'maps MUS channels 9-14 to MIDI 10-15 (skip percussion)' do
      expect(described_class.midi_channel(9)).to eq(10)
      expect(described_class.midi_channel(14)).to eq(15)
    end

    it 'handles multi-byte VLQ delays' do
      # Delay of 200 = 0x81 0x48 in VLQ (128 + 72)
      data = build_mus_data([
        mus_event(1, 0, note: 60, velocity: 100, last: true, delay: 200),
        mus_end,
      ])
      events = described_class.parse(data)
      end_evt = events.find { |e| e.type == MusPlayer::MidiEventType::END_TRACK }
      expect(end_evt.tick).to eq(200)
    end

    it 'remembers last velocity per channel' do
      data = build_mus_data([
        mus_event(1, 0, note: 60, velocity: 110),       # Set velocity
        mus_event(1, 0, note: 64, velocity: nil),        # Reuse last velocity
        mus_end,
      ])
      events = described_class.parse(data)
      notes = events.select { |e| e.type == MusPlayer::MidiEventType::NOTE_ON }
      expect(notes[0].data2).to eq(110)
      expect(notes[1].data2).to eq(110)  # Same as previous
    end

    context 'with real WAD data' do
      it 'parses D_E1M1 into reasonable events' do
        skip_without_wad
        data = read_wad_lump(wad_path, 'D_E1M1')
        events = described_class.parse(data)

        expect(events.size).to be > 100
        expect(events.last.type).to eq(MusPlayer::MidiEventType::END_TRACK)

        # Duration should be ~96 seconds (13440 ticks at 140 Hz)
        duration = events.last.tick.to_f / 140
        expect(duration).to be_between(90, 110)
      end

      it 'parses D_INTRO' do
        skip_without_wad
        data = read_wad_lump(wad_path, 'D_INTRO')
        events = described_class.parse(data)
        expect(events.size).to be > 10
      end

      it 'parses all music lumps without error' do
        skip_without_wad
        %w[D_E1M1 D_E1M2 D_E1M3 D_E1M4 D_E1M5 D_E1M6 D_E1M7 D_E1M8 D_E1M9
           D_INTRO D_INTROA D_INTER D_VICTOR].each do |lump|
          data = read_wad_lump(wad_path, lump)
          next unless data
          events = described_class.parse(data)
          expect(events).not_to be_empty, "#{lump} produced no events"
          expect(events.last.tick).to be < 100_000, "#{lump} tick overflow (#{events.last.tick})"
        end
      end
    end
  end

  # --- Test helpers: build minimal MUS binary data ---

  def build_mus_data(event_bytes)
    score = event_bytes.flatten.pack('C*')
    header = "MUS\x1a".b
    header << [score.size].pack('v')   # score_len
    header << [14].pack('v')           # score_start
    header << [1, 0, 0].pack('vvv')    # channels, secondary, instruments
    header + score
  end

  def mus_event(type, channel, note: 0, velocity: nil, last: false, delay: nil)
    bytes = []
    status = (type << 4) | (channel & 0x0F)
    status |= 0x80 if last || delay
    bytes << status

    case type
    when 0 # Release
      bytes << (note & 0x7F)
    when 1 # Play
      if velocity
        bytes << (note | 0x80)
        bytes << (velocity & 0x7F)
      else
        bytes << (note & 0x7F)
      end
    end

    if delay
      bytes.concat(encode_vlq(delay))
    end

    bytes
  end

  def mus_ctrl(type_unused, channel, ctrl:, value:, last: false, delay: nil)
    bytes = []
    status = (4 << 4) | (channel & 0x0F)
    status |= 0x80 if last || delay
    bytes << status
    bytes << (ctrl & 0x7F)
    bytes << (value & 0x7F)
    bytes.concat(encode_vlq(delay)) if delay
    bytes
  end

  def mus_pitch(channel, bend:, last: false, delay: nil)
    bytes = []
    status = (2 << 4) | (channel & 0x0F)
    status |= 0x80 if last || delay
    bytes << status
    bytes << (bend & 0xFF)
    bytes.concat(encode_vlq(delay)) if delay
    bytes
  end

  def mus_end
    [0x60]  # type 6, channel 0
  end

  def encode_vlq(value)
    return [0] if value.nil? || value == 0
    bytes = []
    bytes.unshift(value & 0x7F)
    value >>= 7
    while value > 0
      bytes.unshift((value & 0x7F) | 0x80)
      value >>= 7
    end
    bytes
  end
end
