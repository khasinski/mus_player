# frozen_string_literal: true

require 'tmpdir'
require 'fileutils'

module MusPlayer
  # High-level API: load MUS data, render to WAV, play via Gosu.
  class Player
    def initialize
      @temp_dir = File.join(Dir.tmpdir, "mus_player_#{Process.pid}")
      FileUtils.mkdir_p(@temp_dir)
      @cache = {}
      @current_song = nil
    end

    # Play MUS data (binary string). Renders to WAV and plays via Gosu::Song.
    def play_mus(data, name: 'track', loop: true)
      wav_path = render_to_file(data, name)
      return unless wav_path

      @current_song&.stop
      @current_song = Gosu::Song.new(wav_path)
      @current_song.play(loop)
    end

    # Play a MUS lump from a WAD file
    def play_wad_lump(wad, lump_name, loop: true)
      data = wad.read_lump(lump_name)
      return unless data
      play_mus(data, name: lump_name, loop: loop)
    end

    # Play MUS from a file path
    def play_file(path, loop: true)
      data = File.binread(path)
      play_mus(data, name: File.basename(path, '.*'), loop: loop)
    end

    def stop
      @current_song&.stop
      @current_song = nil
    end

    def playing?
      @current_song&.playing? || false
    end

    def volume=(vol)
      @current_song&.volume = vol.clamp(0.0, 1.0) if @current_song
    end

    # Render MUS data to WAV without playing
    def render(data)
      events = MusParser.parse(data)
      renderer = Renderer.new(events)
      renderer.render_wav
    end

    def cleanup
      FileUtils.rm_rf(@temp_dir) if Dir.exist?(@temp_dir)
    end

    private

    def render_to_file(data, name)
      return @cache[name] if @cache[name]

      events = MusParser.parse(data)
      renderer = Renderer.new(events)
      wav_data = renderer.render_wav

      path = File.join(@temp_dir, "#{name}.wav")
      File.binwrite(path, wav_data)
      @cache[name] = path
      path
    rescue => e
      warn "MusPlayer: render failed for #{name}: #{e.message}"
      nil
    end
  end
end
