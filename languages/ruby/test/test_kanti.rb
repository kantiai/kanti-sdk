#!/usr/bin/env ruby
# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))
require "kanti_tts"

def fnv1a(bytes, sum = 2_166_136_261)
  bytes.each_byte do |b|
    sum = ((sum ^ b) * 16_777_619) & 0xFFFFFFFF
  end
  sum
end

raise "sample rate mismatch" unless KantiTts::SAMPLE_RATE == 24_000
raise "default seed mismatch" unless KantiTts::DEFAULT_SEED == 0x5EED1234

# Typed empty text error
begin
  KantiTts.say("   ")
  raise "expected EmptyTextError"
rescue KantiTts::EmptyTextError
  # ok
end

# Early abort check
abort_calls = 0
begin
  KantiTts.stream("Hello, welcome to Kanti.") do |_chunk|
    abort_calls += 1
    false
  end
  raise "expected KantiTts::Error on abort"
rescue KantiTts::Error
  raise "expected 1 chunk before abort" unless abort_calls == 1
end

sent_path = ARGV[0] || File.expand_path("../../test/sentences.txt", __dir__)
exp_path = ARGV[1] || File.expand_path("../../test/expected.txt", __dir__)

sentences = File.readlines(sent_path, chomp: true)
expected = File.readlines(exp_path, chomp: true).map { |l| l.split.map(&:to_i) }
raise "expected 50 sentences" unless sentences.length == 50 && expected.length == 50

sentences.each_with_index do |line, i|
  idx, exp_n, exp_h = expected[i]

  # 1) say_pcm
  pcm = KantiTts.say_pcm(line)
  raise "say_pcm len mismatch line #{idx}" unless pcm.bytesize == exp_n * 2
  h = fnv1a(pcm)
  raise "say_pcm hash mismatch line #{idx}: #{h} != #{exp_h}" unless h == exp_h

  # 2) stream
  sh = 2_166_136_261
  sn = KantiTts.stream(line) { |chunk| sh = fnv1a(chunk, sh) }
  raise "stream mismatch line #{idx}: (#{sn},#{sh}) != (#{exp_n},#{exp_h})" unless sn == exp_n && sh == exp_h

  # 3) wav
  wav = KantiTts.wav(line)
  raise "wav len/header mismatch line #{idx}" unless wav.bytesize == 44 + exp_n * 2 && wav.start_with?("RIFF")
  wh = fnv1a(wav.byteslice(44..))
  raise "wav hash mismatch line #{idx}: #{wh} != #{exp_h}" unless wh == exp_h
end

# Concurrent threads (GVL released)
t1 = Thread.new { KantiTts.say_pcm(sentences[0]) }
t2 = Thread.new { KantiTts.say_pcm(sentences[1]) }
raise "thread 1 mismatch" unless fnv1a(t1.value) == expected[0][2]
raise "thread 2 mismatch" unless fnv1a(t2.value) == expected[1][2]

puts "kanti-ruby: #{sentences.length} of #{sentences.length} sentences match sample for sample"
