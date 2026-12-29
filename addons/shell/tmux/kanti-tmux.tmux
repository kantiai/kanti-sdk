#!/usr/bin/env sh
# tmux plugin for Kanti Tiny (TPM compatible)
# Add to ~/.tmux.conf:
#   run-shell /path/to/kanti-sdk/addons/shell/tmux/kanti-tmux.tmux

CURRENT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
NOTIFY="$CURRENT_DIR/../kanti-notify"

# Prefix + K: read current tmux paste buffer aloud offline
tmux bind-key K run-shell -b "tmux show-buffer | head -c 4000 | '$NOTIFY' --stdin"

# Announce when a monitored window goes silent (e.g. long build finished in background window)
tmux set-hook -g alert-silence "run-shell -b \"'$NOTIFY' 'Background tmux window finished.'\""
