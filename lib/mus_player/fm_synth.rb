# frozen_string_literal: true

module MusPlayer
  # 2-operator FM synthesizer with ADSR envelope.
  # Generates PCM audio samples for a single voice.
  class FMSynth
    SAMPLE_RATE = 22050
    TWO_PI = 2.0 * Math::PI

    # MIDI note to frequency (A4 = 440Hz)
    def self.note_freq(note)
      440.0 * (2.0 ** ((note - 69) / 12.0))
    end

    # A single voice (one active note)
    class Voice
      attr_reader :note, :channel, :done

      def initialize(freq, velocity, patch)
        @freq = freq
        @velocity = velocity / 127.0
        @patch = patch
        @phase_c = 0.0  # Carrier phase
        @phase_m = 0.0  # Modulator phase
        @time = 0.0
        @released = false
        @release_time = 0.0
        @release_level = 0.0
        @done = false
        @note = 0
        @channel = 0

        # ADSR params
        @attack = patch[:attack]
        @decay = patch[:decay]
        @sustain_level = patch[:sustain]
        @release = patch[:release]
        @mod_idx = patch[:mod_idx]
        @ratio = patch[:ratio]
        @algo = patch[:algo]
      end

      def release!
        return if @released
        @released = true
        @release_time = @time
        @release_level = envelope(@time)
      end

      def sample(dt)
        return 0.0 if @done

        env = if @released
                release_elapsed = @time - @release_time
                if release_elapsed >= @release
                  @done = true
                  return 0.0
                end
                @release_level * (1.0 - release_elapsed / @release)
              else
                e = envelope(@time)
                # Auto-release when sustain is 0 and we've passed attack+decay
                if !@released && @sustain_level == 0.0 && @time >= @attack + @decay
                  release!
                end
                e
              end

        # Modulator oscillator
        mod = Math.sin(@phase_m) * @mod_idx * env

        # Carrier oscillator
        out = case @algo
              when :fm
                Math.sin(@phase_c + mod)
              when :add
                (Math.sin(@phase_c) + Math.sin(@phase_m) * 0.3) / 1.3
              else
                Math.sin(@phase_c + mod)
              end

        # Advance phases
        @phase_c += TWO_PI * @freq * dt
        @phase_m += TWO_PI * @freq * @ratio * dt
        @phase_c -= TWO_PI if @phase_c > TWO_PI
        @phase_m -= TWO_PI if @phase_m > TWO_PI

        @time += dt

        out * env * @velocity
      end

      private

      def envelope(t)
        if t < @attack
          # Attack
          t / @attack
        elsif t < @attack + @decay
          # Decay
          1.0 - (1.0 - @sustain_level) * ((t - @attack) / @decay)
        else
          # Sustain
          @sustain_level
        end
      end
    end

    # Percussion voice (short, no sustain)
    class PercVoice < Voice
      def initialize(perc_def, velocity)
        patch = {
          algo: :fm, ratio: perc_def[:ratio], mod_idx: perc_def[:mod_idx],
          attack: 0.001, decay: perc_def[:decay], sustain: 0.0,
          release: 0.01, waveform: :sine,
        }
        super(perc_def[:freq], velocity, patch)
      end
    end
  end
end
