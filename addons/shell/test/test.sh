#!/bin/sh
# Real shells in a real terminal (tmux). KANTI_TEST_OUT collects what was said instead of a sound card.
set -eu
R="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"; W="$(mktemp -d)"
trap 'tmux -L kn kill-server 2>/dev/null || true; rm -rf "$W"' EXIT
i=0
while IFS= read -r line; do
  i=$((i + 1)); "$R/kanti-notify" -o "$W/a.wav" "$line"
  tail -c +45 "$W/a.wav" > "$W/a.pcm"; echo "$i $(python3 "$R/test/fnv.py" "$W/a.pcm")"
done < "$R/test/sentences.txt" > "$W/got.txt"
cmp "$W/got.txt" "$R/test/expected.txt" && echo "50 of 50 sentences match, sample for sample"

said() { "$R/kanti-notify" --dry-run "$@"; }
[ "$(said --cmd cargo_test --status 0 --duration 14)" = "cargo test finished in 14 seconds." ]
[ "$(said --cmd pytest --status 2 --duration 65)" = "pytest failed with exit code 2 after 1 minute 5 seconds." ]
"$R/kanti-notify" -o "$W/m.wav" "-5 degrees outside." && [ "$(wc -c < "$W/m.wav")" -gt 40000 ]
if "$R/kanti-notify" "  " 2>/dev/null; then echo "empty text was accepted"; exit 1; fi
rc=0; "$R/kanti-notify" --dry-run -- sh -c 'exit 7' || rc=$?; [ $rc = 7 ]

# A stand-in for the voice that writes down what it was asked to say.
printf '#!/bin/sh\necho "$@" >> "%s/said"\n' "$W" > "$W/spy"; chmod +x "$W/spy"
export KANTI_NOTIFY_BIN="$W/spy" KANTI_NOTIFY_MIN_SECONDS=2
shell() { # name, command that starts it
  : > "$W/said"
  tmux -L kn new-session -d -s "$1" -x 100 -y 30 -e KANTI_NOTIFY_BIN="$W/spy" -e KANTI_NOTIFY_MIN_SECONDS=2 "$2"
  sleep 3
  tmux -L kn send-keys -t "$1" 'sleep 3' Enter; sleep 4
  tmux -L kn send-keys -t "$1" 'true' Enter; sleep 1
  tmux -L kn send-keys -t "$1" '(sudo=1 sleep 3; exit 4)' Enter; sleep 4
  tmux -L kn send-keys -t "$1" 'kanti-notify hello there' Enter; sleep 1
  cat "$W/said"; [ "$(wc -l < "$W/said")" -eq 3 ]
  head -1 "$W/said" | grep -q -- "--cmd sleep --status 0 --duration [34]"
  sed -n 2p "$W/said" | grep -q -- "--cmd sleep --status 4 --duration [34]"
  tail -1 "$W/said" | grep -qx "hello there"
  tmux -L kn kill-session -t "$1"; echo "$1: PASS"
}
mkdir "$W/z"; echo skip_global_compinit=1 > "$W/z/.zshenv"; echo "source '$R/kanti-notify.plugin.zsh'" > "$W/z/.zshrc"
shell zsh "env ZDOTDIR=$W/z zsh -i"
echo "source '$R/bash/kanti-notify.bash'" > "$W/bashrc"
if [ "$(bash -c 'echo $((BASH_VERSINFO[0] * 10 + BASH_VERSINFO[1]))')" -ge 44 ]; then
  shell bash "bash --rcfile $W/bashrc -i"
else # macOS: no commands in brackets
  tmux -L kn new-session -d -s old -e KANTI_NOTIFY_BIN="$W/spy" -e KANTI_NOTIFY_MIN_SECONDS=2 "bash --rcfile $W/bashrc -i"; : > "$W/said"; sleep 3
  tmux -L kn send-keys -t old 'sleep 3' Enter; sleep 4; cat "$W/said"; grep -q -- "--cmd sleep --status 0 --duration [34]" "$W/said"; echo "bash 3.2: PASS"
fi
if [ -n "${OMZ_HOME:-}" ]; then echo skip_global_compinit=1 >> "$OMZ_HOME/.zshenv"; shell oh-my-zsh "env HOME=$OMZ_HOME ZDOTDIR=$OMZ_HOME zsh -i"; fi
