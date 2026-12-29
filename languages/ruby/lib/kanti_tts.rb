# frozen_string_literal: true

require "tempfile"
require_relative "kanti_tts/version"
require_relative "kanti_tts/kanti_tts_native"

module KantiTts
  module_function

  # Returns signed 16-bit PCM samples as a binary String (little-endian int16, 24 kHz mono).
  def say_pcm(text, seed: DEFAULT_SEED)
    raise EmptyTextError, "text must not be empty" if text.nil? || text.strip.empty?
    _say_pcm(text.to_s, seed)
  end

  # Returns signed 16-bit PCM samples as an Array of Integers (24 kHz mono).
  def say(text, seed: DEFAULT_SEED)
    say_pcm(text, seed: seed).unpack("s<*")
  end

  # Returns a complete 24 kHz mono 16-bit WAV byte String.
  def wav(text, seed: DEFAULT_SEED)
    raise EmptyTextError, "text must not be empty" if text.nil? || text.strip.empty?
    _wav(text.to_s, seed)
  end

  # Writes a WAV file atomically.
  def wav_to_file(text, path, seed: DEFAULT_SEED)
    bytes = wav(text, seed: seed)
    part = "#{path}.part"
    File.binwrite(part, bytes)
    File.rename(part, path)
    path
  end

  # Streams little-endian int16 PCM chunks (up to 192 samples per yield).
  # Return false from the block to abort early.
  def stream(text, seed: DEFAULT_SEED, &block)
    raise ArgumentError, "block required" unless block
    raise EmptyTextError, "text must not be empty" if text.nil? || text.strip.empty?
    _stream(text.to_s, seed, &block)
  end

  # Plays speech through the platform audio player in a background thread.
  def speak(text, seed: DEFAULT_SEED)
    bytes = wav(text, seed: seed)
    Thread.new do
      Tempfile.create(["kanti-", ".wav"]) do |f|
        f.binmode
        f.write(bytes)
        f.flush
        if system("which afplay >/dev/null 2>&1")
          system("afplay", f.path)
        elsif system("which paplay >/dev/null 2>&1")
          system("paplay", f.path)
        elsif system("which aplay >/dev/null 2>&1")
          system("aplay", "-q", f.path)
        end
      end
    end
  end
end
