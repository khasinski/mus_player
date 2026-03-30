# frozen_string_literal: true

Gem::Specification.new do |s|
  s.name        = 'mus_player'
  s.version     = '0.1.0'
  s.summary     = 'DOOM MUS music format player in pure Ruby'
  s.description = 'Converts DOOM MUS format to PCM audio using a built-in FM synthesizer. No external MIDI tools needed.'
  s.authors     = ['Chris Hasinski']
  s.email       = ['krzysztof.hasinski@gmail.com']
  s.homepage    = 'https://github.com/khasinski/mus_player'
  s.license     = 'MIT'
  s.required_ruby_version = '>= 3.1'

  s.files = Dir['lib/**/*.rb', 'bin/*', 'README.md', 'LICENSE']
  s.executables = ['mus_player']

  s.add_dependency 'gosu', '~> 1.4'
end
