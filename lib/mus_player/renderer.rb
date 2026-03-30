# frozen_string_literal: true

module MusPlayer
  # Renders MUS events into PCM audio using the FM synthesizer.
  # Produces 16-bit signed mono WAV data.
  class Renderer
    SAMPLE_RATE = FMSynth::SAMPLE_RATE
    TICKS_PER_SECOND = 140  # DOOM's MUS playback rate (140 Hz)
    MAX_VOICES = 48
    MASTER_VOLUME = 0.4

    def initialize(events)
      @events = events
      @voices = []
      @channel_programs = Array.new(16, 0)
      @channel_volume = Array.new(16, 100)
      @channel_pan = Array.new(16, 64)
    end

    # Render all events to a WAV binary string.
    # Returns the raw WAV file data.
    def render_wav
      samples = render_pcm
      build_wav(samples)
    end

    # Render to PCM (array of floats -1.0..1.0)
    def render_pcm
      return [] if @events.empty?

      # Find total duration
      last_tick = @events.last.tick
      total_seconds = last_tick.to_f / TICKS_PER_SECOND + 2.0  # 2s padding for release
      total_samples = (total_seconds * SAMPLE_RATE).to_i

      dt = 1.0 / SAMPLE_RATE
      samples_per_tick = SAMPLE_RATE.to_f / TICKS_PER_SECOND

      pcm = Array.new(total_samples, 0.0)
      event_idx = 0
      current_tick = 0.0

      total_samples.times do |i|
        # Process events that should fire at this sample
        current_tick = i.to_f / samples_per_tick

        while event_idx < @events.size && @events[event_idx].tick <= current_tick
          process_event(@events[event_idx])
          event_idx += 1
        end

        # Mix all active voices
        mix = 0.0
        @voices.reject! do |voice|
          if voice.done
            true
          else
            mix += voice.sample(dt)
            false
          end
        end

        pcm[i] = mix * MASTER_VOLUME
      end

      pcm
    end

    private

    def process_event(evt)
      case evt.type
      when MidiEventType::NOTE_ON
        if evt.channel == 9
          # Percussion
          perc = GMPatches.percussion(evt.data1)
          if perc
            voice = FMSynth::PercVoice.new(perc, evt.data2)
            add_voice(voice)
          end
        else
          freq = FMSynth.note_freq(evt.data1)
          patch = GMPatches.get(@channel_programs[evt.channel])
          voice = FMSynth::Voice.new(freq, evt.data2, patch)
          voice.instance_variable_set(:@note, evt.data1)
          voice.instance_variable_set(:@channel, evt.channel)
          add_voice(voice)
        end

      when MidiEventType::NOTE_OFF
        # Release the oldest voice matching this note+channel
        @voices.each do |v|
          if v.channel == evt.channel && v.note == evt.data1 && !v.done
            v.release!
            break
          end
        end

      when MidiEventType::PROGRAM_CHANGE
        @channel_programs[evt.channel] = evt.data1

      when MidiEventType::CONTROLLER
        case evt.data1
        when 7  # Volume
          @channel_volume[evt.channel] = evt.data2
        when 10 # Pan
          @channel_pan[evt.channel] = evt.data2
        when 120, 123 # All sounds/notes off
          @voices.reject! { |v| v.channel == evt.channel }
        end

      when MidiEventType::PITCH_BEND
        # Not implemented yet (would need to adjust voice frequencies)
      end
    end

    def add_voice(voice)
      # Evict oldest voice if at capacity
      if @voices.size >= MAX_VOICES
        oldest = @voices.min_by { |v| v.done ? -1 : 0 }
        @voices.delete(oldest) if oldest
      end
      @voices << voice
    end

    def build_wav(pcm)
      num_samples = pcm.size
      data_size = num_samples * 2  # 16-bit = 2 bytes per sample

      wav = "RIFF".b
      wav << [36 + data_size].pack('V')  # File size - 8
      wav << "WAVE".b

      # fmt chunk
      wav << "fmt ".b
      wav << [16].pack('V')           # Chunk size
      wav << [1].pack('v')            # PCM format
      wav << [1].pack('v')            # Mono
      wav << [SAMPLE_RATE].pack('V')  # Sample rate
      wav << [SAMPLE_RATE * 2].pack('V')  # Byte rate
      wav << [2].pack('v')            # Block align
      wav << [16].pack('v')           # Bits per sample

      # data chunk
      wav << "data".b
      wav << [data_size].pack('V')

      # Convert float samples to 16-bit signed
      pcm.each do |s|
        s = s.clamp(-1.0, 1.0)
        wav << [(s * 32767).to_i].pack('s<')
      end

      wav
    end
  end
end
