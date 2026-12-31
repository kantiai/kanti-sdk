# frozen_string_literal: true

require_relative "lib/kanti_tts/version"

Gem::Specification.new do |spec|
  spec.name          = "kanti-tts"
  spec.version       = KantiTts::VERSION
  spec.authors       = ["Kanti AI"]
  spec.email         = ["desk@kantiai.com"]
  spec.summary       = "Offline English text to speech (TTS) in 254 KB, voice included"
  spec.description   = "A small English voice that speaks offline. The gem holds the engine and the voice in 254 KB and makes 24 kHz speech with no server, no API key and no download while it runs. Say it out loud, write a WAV or stream samples. For accessibility, alerts, kiosks, robots and games."
  spec.homepage      = "https://kantiai.com/?utm_source=rubygems.org&utm_medium=listing"
  spec.metadata      = {
    "source_code_uri" => "https://github.com/kantiai/kanti-sdk/tree/main/languages/ruby",
    "documentation_uri" => "https://github.com/kantiai/kanti-sdk/blob/main/languages/ruby/README.md",
    "bug_tracker_uri" => "https://github.com/kantiai/kanti-sdk/issues",
    "changelog_uri" => "https://github.com/kantiai/kanti-sdk/blob/main/CHANGELOG.md"
  }
  spec.license       = "Apache-2.0"
  spec.required_ruby_version = ">= 3.0"

  spec.files         = Dir[
    "lib/**/*.rb",
    "ext/**/*.{c,h,inc,rb}",
    "LICENSE",
    "NOTICE",
    "CMUDICT-LICENSE",
    "README.md"
  ]
  spec.extensions    = ["ext/kanti_tts/extconf.rb"]
  spec.require_paths = ["lib"]
end
