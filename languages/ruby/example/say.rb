#!/usr/bin/env ruby
# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))
require "kanti_tts"

text = ARGV[0] || "Your coffee is ready."
out = ARGV[1] || "kanti.wav"
KantiTts.wav_to_file(text, out)
puts "Wrote #{out} (kanti #{KantiTts.native_version}, #{KantiTts::SAMPLE_RATE} Hz)"
