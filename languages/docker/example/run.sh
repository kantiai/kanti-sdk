#!/bin/sh
# Build and run the FROM scratch Docker image on localhost:8080.
set -eu
docker build -f docker/Dockerfile -t kanti-tts:local .
docker run --rm -p 127.0.0.1:8080:8080 kanti-tts:local
