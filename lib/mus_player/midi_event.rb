# frozen_string_literal: true

module MusPlayer
  # Represents a single MIDI-like event with timing.
  MidiEvent = Struct.new(:tick, :type, :channel, :data1, :data2)

  # Event type constants
  module MidiEventType
    NOTE_ON = :note_on
    NOTE_OFF = :note_off
    PROGRAM_CHANGE = :program_change
    CONTROLLER = :controller
    PITCH_BEND = :pitch_bend
    END_TRACK = :end_track
  end
end
