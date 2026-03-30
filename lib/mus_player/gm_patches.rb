# frozen_string_literal: true

module MusPlayer
  # General MIDI instrument definitions for the FM synthesizer.
  # Each patch defines oscillator parameters for a 2-operator FM voice.
  #
  # Parameters:
  #   algo:     :fm (modulator->carrier) or :add (additive)
  #   ratio:    modulator frequency ratio to carrier
  #   mod_idx:  modulation index (FM depth)
  #   attack:   attack time in seconds
  #   decay:    decay time in seconds
  #   sustain:  sustain level (0.0..1.0)
  #   release:  release time in seconds
  #   waveform: :sine, :square, :saw, :triangle
  module GMPatches
    DEFAULT = {
      algo: :fm, ratio: 1.0, mod_idx: 1.0,
      attack: 0.01, decay: 0.2, sustain: 0.6, release: 0.15,
      waveform: :sine,
    }.freeze

    # Simplified GM patches grouped by category
    # DOOM primarily uses patches 0-80
    PATCHES = {
      # Piano family (0-7)
      0  => { algo: :fm, ratio: 1.0, mod_idx: 2.0, attack: 0.005, decay: 0.8, sustain: 0.0, release: 0.3, waveform: :sine },
      1  => { algo: :fm, ratio: 1.0, mod_idx: 1.5, attack: 0.005, decay: 0.6, sustain: 0.0, release: 0.25, waveform: :sine },
      2  => { algo: :fm, ratio: 1.0, mod_idx: 2.5, attack: 0.005, decay: 0.5, sustain: 0.0, release: 0.2, waveform: :sine },
      3  => { algo: :fm, ratio: 2.0, mod_idx: 1.5, attack: 0.005, decay: 0.4, sustain: 0.0, release: 0.2, waveform: :sine },
      4  => { algo: :fm, ratio: 3.0, mod_idx: 1.0, attack: 0.005, decay: 0.5, sustain: 0.0, release: 0.2, waveform: :sine },
      5  => { algo: :fm, ratio: 1.0, mod_idx: 1.8, attack: 0.005, decay: 0.7, sustain: 0.0, release: 0.3, waveform: :sine },

      # Organ family (16-23)
      16 => { algo: :add, ratio: 2.0, mod_idx: 0.3, attack: 0.02, decay: 0.1, sustain: 0.9, release: 0.1, waveform: :sine },
      17 => { algo: :add, ratio: 2.0, mod_idx: 0.5, attack: 0.02, decay: 0.1, sustain: 0.85, release: 0.1, waveform: :sine },
      18 => { algo: :add, ratio: 3.0, mod_idx: 0.4, attack: 0.01, decay: 0.1, sustain: 0.9, release: 0.1, waveform: :sine },
      19 => { algo: :fm, ratio: 1.0, mod_idx: 0.8, attack: 0.05, decay: 0.1, sustain: 0.85, release: 0.15, waveform: :sine },

      # Guitar family (24-31)
      24 => { algo: :fm, ratio: 2.0, mod_idx: 1.2, attack: 0.005, decay: 0.4, sustain: 0.2, release: 0.15, waveform: :sine },
      25 => { algo: :fm, ratio: 1.0, mod_idx: 1.5, attack: 0.005, decay: 0.5, sustain: 0.15, release: 0.2, waveform: :sine },
      26 => { algo: :fm, ratio: 2.0, mod_idx: 0.8, attack: 0.005, decay: 0.3, sustain: 0.1, release: 0.1, waveform: :sine },
      27 => { algo: :fm, ratio: 3.0, mod_idx: 1.0, attack: 0.005, decay: 0.4, sustain: 0.1, release: 0.15, waveform: :sine },

      # Distortion guitar (29-30) - used heavily in DOOM
      29 => { algo: :fm, ratio: 1.0, mod_idx: 4.0, attack: 0.005, decay: 0.3, sustain: 0.7, release: 0.15, waveform: :sine },
      30 => { algo: :fm, ratio: 1.0, mod_idx: 5.0, attack: 0.005, decay: 0.2, sustain: 0.8, release: 0.1, waveform: :sine },

      # Bass family (32-39)
      32 => { algo: :fm, ratio: 1.0, mod_idx: 1.5, attack: 0.005, decay: 0.3, sustain: 0.4, release: 0.1, waveform: :sine },
      33 => { algo: :fm, ratio: 1.0, mod_idx: 2.0, attack: 0.005, decay: 0.25, sustain: 0.3, release: 0.1, waveform: :sine },
      34 => { algo: :fm, ratio: 0.5, mod_idx: 1.0, attack: 0.005, decay: 0.3, sustain: 0.3, release: 0.1, waveform: :sine },
      35 => { algo: :fm, ratio: 1.0, mod_idx: 3.0, attack: 0.005, decay: 0.2, sustain: 0.5, release: 0.1, waveform: :sine },

      # Strings (48-55)
      48 => { algo: :add, ratio: 2.0, mod_idx: 0.3, attack: 0.08, decay: 0.2, sustain: 0.7, release: 0.3, waveform: :saw },
      49 => { algo: :add, ratio: 2.0, mod_idx: 0.2, attack: 0.1, decay: 0.2, sustain: 0.7, release: 0.3, waveform: :saw },

      # Brass (56-63)
      56 => { algo: :fm, ratio: 1.0, mod_idx: 2.0, attack: 0.03, decay: 0.15, sustain: 0.8, release: 0.1, waveform: :sine },
      57 => { algo: :fm, ratio: 1.0, mod_idx: 1.8, attack: 0.03, decay: 0.15, sustain: 0.75, release: 0.1, waveform: :sine },
      58 => { algo: :fm, ratio: 1.0, mod_idx: 1.5, attack: 0.04, decay: 0.15, sustain: 0.7, release: 0.12, waveform: :sine },
      60 => { algo: :fm, ratio: 1.0, mod_idx: 1.2, attack: 0.04, decay: 0.15, sustain: 0.7, release: 0.15, waveform: :sine },
      61 => { algo: :fm, ratio: 2.0, mod_idx: 1.5, attack: 0.02, decay: 0.15, sustain: 0.75, release: 0.1, waveform: :sine },

      # Synth lead (80-87)
      80 => { algo: :add, ratio: 1.0, mod_idx: 0.0, attack: 0.01, decay: 0.1, sustain: 0.8, release: 0.1, waveform: :square },
      81 => { algo: :add, ratio: 1.0, mod_idx: 0.0, attack: 0.01, decay: 0.1, sustain: 0.8, release: 0.1, waveform: :saw },
    }.freeze

    # Percussion (MIDI channel 9). Key number -> sound characteristics.
    PERCUSSION = {
      35 => { freq: 55,   decay: 0.3,  mod_idx: 8.0, ratio: 0.5 },   # Acoustic bass drum
      36 => { freq: 60,   decay: 0.25, mod_idx: 10.0, ratio: 0.5 },  # Bass drum 1
      38 => { freq: 200,  decay: 0.15, mod_idx: 12.0, ratio: 2.3 },  # Acoustic snare
      40 => { freq: 200,  decay: 0.12, mod_idx: 15.0, ratio: 2.3 },  # Electric snare
      42 => { freq: 800,  decay: 0.05, mod_idx: 6.0, ratio: 7.1 },   # Closed hi-hat
      44 => { freq: 800,  decay: 0.04, mod_idx: 5.0, ratio: 7.1 },   # Pedal hi-hat
      46 => { freq: 700,  decay: 0.15, mod_idx: 5.0, ratio: 7.1 },   # Open hi-hat
      49 => { freq: 400,  decay: 0.4,  mod_idx: 4.0, ratio: 5.3 },   # Crash cymbal
      51 => { freq: 500,  decay: 0.3,  mod_idx: 3.0, ratio: 5.3 },   # Ride cymbal
      41 => { freq: 100,  decay: 0.2,  mod_idx: 6.0, ratio: 1.5 },   # Low tom
      43 => { freq: 120,  decay: 0.2,  mod_idx: 6.0, ratio: 1.5 },   # High floor tom
      45 => { freq: 150,  decay: 0.18, mod_idx: 5.0, ratio: 1.5 },   # Low tom
      47 => { freq: 180,  decay: 0.15, mod_idx: 5.0, ratio: 1.5 },   # Low-mid tom
      48 => { freq: 220,  decay: 0.15, mod_idx: 5.0, ratio: 1.5 },   # Hi-mid tom
      50 => { freq: 250,  decay: 0.12, mod_idx: 5.0, ratio: 1.5 },   # High tom
    }.freeze

    def self.get(program)
      PATCHES[program] || DEFAULT
    end

    def self.percussion(note)
      PERCUSSION[note]
    end
  end
end
