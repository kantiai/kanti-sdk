#!/bin/sh
# Makes the stand-alone repositories from this one: sh integrations/make-repos.sh OUT_FOLDER
# Shops such as Pipecat, ComfyUI, SillyTavern, Home Assistant, Unraid, Umbrel and Pinokio each want a repository of their own.
set -eu
out=${1:?usage: make-repos.sh OUT_FOLDER}
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$out"
out=$(cd "$out" && pwd)

copy() { # FOLDER_HERE REPOSITORY
  test ! -e "$out/$2" || { echo "$out/$2 exists already" >&2; exit 1; }
  mkdir "$out/$2"
  (cd "$root" && git archive HEAD:"$1") | tar -x -C "$out/$2"
}

copy integrations/pipecat pipecat-kanti
copy integrations/comfyui ComfyUI-Kanti
copy integrations/sillytavern SillyTavern-Kanti
copy integrations/home-assistant home-assistant-apps
copy integrations/home-servers home-server-apps
copy integrations/codex codex-plugins

# SillyTavern lists an extension only when the source of its WebAssembly is in the same repository.
source=$out/SillyTavern-Kanti/source
mkdir -p "$source"
(cd "$root" && git archive HEAD engine bridge npm/build.sh npm/embed.mjs npm/src test/sentences.txt test/expected.txt \
  LICENSE NOTICE CMUDICT-LICENSE SHA256SUMS) | tar -x -C "$source"

# The voice travels inside the Codex plugin.
scripts=$out/codex-plugins/plugins/kanti-voice/scripts
mkdir -p "$scripts"
(cd "$root/addons/coding-assistants" && git archive HEAD kanti-agent-hook.mjs kanti-wasm.mjs wasm LICENSE NOTICE CMUDICT-LICENSE) | tar -x -C "$scripts"

copy integrations/pinokio kanti-pinokio
copy integrations/iobroker ioBroker.kanti-tts
copy addons/n8n n8n-nodes-kanti-tts

copy integrations/ros2 kanti_tts_ros
vendor=$out/kanti_tts_ros/vendor
mkdir -p "$vendor"
(cd "$root/languages" && git archive HEAD engine c/include c/src NOTICE CMUDICT-LICENSE) | tar -x -C "$vendor"

ls "$out"
