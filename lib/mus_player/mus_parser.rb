# frozen_string_literal: true

module MusPlayer
  # Parses DOOM's MUS format into a list of timed MidiEvents.
  # MUS is a simplified MIDI-like format used in DOOM (1993).
  class MusParser
    MUS_MAGIC = "MUS\x1a"

    # MUS event types (high nibble of status byte)
    RELEASE = 0
    PLAY = 1
    PITCH = 2
    SYSTEM = 3
    CONTROLLER = 4
    END_SCORE = 6

    # MUS controller -> MIDI controller mapping
    CTRL_MAP = {
      0 => :program_change, # Special: becomes program change
      1 => 0,    # Bank select
      2 => 1,    # Modulation
      3 => 7,    # Volume
      4 => 10,   # Pan
      5 => 11,   # Expression
      6 => 91,   # Reverb
      7 => 93,   # Chorus
      8 => 64,   # Sustain pedal
      9 => 67,   # Soft pedal
    }.freeze

    # MUS channel 15 = MIDI percussion (channel 9)
    def self.midi_channel(mus_ch)
      return 9 if mus_ch == 15
      mus_ch < 9 ? mus_ch : mus_ch + 1
    end

    # Parse MUS data (binary string) into an array of MidiEvents sorted by tick.
    def self.parse(data)
      raise Error, "Too small for MUS" if data.size < 14
      raise Error, "Not a MUS file" unless data[0, 4] == MUS_MAGIC

      score_len = data[4, 2].unpack1('v')
      score_start = data[6, 2].unpack1('v')

      pos = score_start
      tick = 0
      events = []
      channel_vel = Array.new(16, 100)

      while pos < data.size
        byte = data.getbyte(pos)
        pos += 1
        break unless byte

        last = (byte & 0x80) != 0
        event_type = (byte >> 4) & 0x07
        mus_ch = byte & 0x0F
        midi_ch = midi_channel(mus_ch)

        case event_type
        when RELEASE
          note = data.getbyte(pos) & 0x7F
          pos += 1
          events << MidiEvent.new(tick, MidiEventType::NOTE_OFF, midi_ch, note, 0)

        when PLAY
          note_byte = data.getbyte(pos)
          pos += 1
          note = note_byte & 0x7F
          if (note_byte & 0x80) != 0
            vol = data.getbyte(pos) & 0x7F
            pos += 1
            channel_vel[mus_ch] = vol
          end
          events << MidiEvent.new(tick, MidiEventType::NOTE_ON, midi_ch, note, channel_vel[mus_ch])

        when PITCH
          # MUS pitch bend is 1 byte (0-255, 128=center), scale to MIDI range (0-16383)
          bend_byte = data.getbyte(pos)
          pos += 1
          bend_val = (bend_byte.to_f / 255 * 16383).to_i
          events << MidiEvent.new(tick, MidiEventType::PITCH_BEND, midi_ch, bend_val, 0)

        when SYSTEM
          ctrl = data.getbyte(pos) & 0x7F
          pos += 1
          case ctrl
          when 10 # All sounds off
            events << MidiEvent.new(tick, MidiEventType::CONTROLLER, midi_ch, 120, 0)
          when 11 # All notes off
            events << MidiEvent.new(tick, MidiEventType::CONTROLLER, midi_ch, 123, 0)
          when 14 # Reset
            events << MidiEvent.new(tick, MidiEventType::CONTROLLER, midi_ch, 121, 0)
          end

        when CONTROLLER
          ctrl_num = data.getbyte(pos) & 0x7F
          ctrl_val = data.getbyte(pos + 1) & 0x7F
          pos += 2
          if ctrl_num == 0
            events << MidiEvent.new(tick, MidiEventType::PROGRAM_CHANGE, midi_ch, ctrl_val, 0)
          else
            midi_ctrl = CTRL_MAP[ctrl_num]
            midi_ctrl = ctrl_num unless midi_ctrl.is_a?(Integer)
            events << MidiEvent.new(tick, MidiEventType::CONTROLLER, midi_ch, midi_ctrl, ctrl_val) if midi_ctrl.is_a?(Integer)
          end

        when END_SCORE
          events << MidiEvent.new(tick, MidiEventType::END_TRACK, 0, 0, 0)
          break
        end

        # Read delay after last event in group
        if last
          delay = 0
          loop do
            db = data.getbyte(pos)
            pos += 1
            break unless db
            delay = (delay << 7) | (db & 0x7F)
            break if (db & 0x80) == 0
          end
          tick += delay
        end
      end

      events
    end

    # Parse from a WAD file lump
    def self.parse_wad_lump(wad, lump_name)
      data = wad.read_lump(lump_name)
      raise Error, "Lump #{lump_name} not found" unless data
      parse(data)
    end
  end
end
