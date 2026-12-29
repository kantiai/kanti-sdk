# frozen_string_literal: true

require_relative "lib/kanti_tts/version"

Gem::Specification.new do |spec|
  spec.name          = "kanti-tts"
  spec.version       = KantiTts::VERSION
  spec.authors       = ["Kanti AI"]
  spec.email         = ["desk@kantiai.com"]
  spec.summary       = "Kanti Tiny English text to speech in 254 KB, engine included"
  spec.description   = "Offline 24 kHz mono English text-to-speech Ruby gem backed by the Kanti Tiny C99 engine."
  spec.homepage      = "https://kantiai.com"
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
