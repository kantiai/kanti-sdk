#!/bin/sh
# Start ./kanti-server first, then request WAV speech over HTTP.
curl -sS -X POST http://127.0.0.1:8080/v1/audio/speech \
  -H 'Content-Type: application/json' \
  -d '{"model":"kanti-tiny","voice":"kanti-tiny","input":"Your coffee is ready.","response_format":"wav"}' \
  --output kanti.wav
echo "Saved kanti.wav"
