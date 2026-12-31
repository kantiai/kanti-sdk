#!/bin/sh
# listen.sh selection | text TEXT | stop.  Exit code 3: nothing to read.
D="$(dirname -- "$0")"; ME="${XDG_RUNTIME_DIR:-/tmp}/kanti-listen-$(id -u)"
stop() { [ -f "$ME.pid" ] || return 0; kill -- -"$(cat "$ME.pid")" 2>/dev/null || kill "$(cat "$ME.pid")" 2>/dev/null; rm -f "$ME.pid"; }
case "$1" in
stop) stop; exit 0 ;;
selection)
    if [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-paste >/dev/null; then T="$(wl-paste --primary --no-newline 2>/dev/null)"
    elif command -v xclip >/dev/null; then T="$(timeout 2 xclip -o -selection primary 2>/dev/null)"
    elif command -v xsel >/dev/null; then T="$(timeout 2 xsel -o -p 2>/dev/null)"
    else echo "Install wl-clipboard or xclip, so that the selected text can be read." >&2; exit 4; fi ;;
text) T="$2" ;;
*) exit 2 ;;
esac
printf %s "$T" | grep -q '[^[:space:][:punct:]]' || exit 3
V="$D/$(uname -s | tr A-Z a-z)-$(uname -m)/kanti-tts"; [ -x "$V" ] || V="$ME.voice.$(cksum < "$V" | cut -d' ' -f1)"
[ -x "$V" ] || { rm -f "$ME".voice.*; cp "$D/$(uname -s | tr A-Z a-z)-$(uname -m)/kanti-tts" "$V" && chmod 700 "$V"; } || exit 5
stop
# A group of its own, so that Stop ends the voice and the player together.
setsid -w sh -c '
echo $$ > "$1.pid"; W="$(mktemp -d)"; trap "rm -rf \"$W\"" EXIT; trap "exit 143" TERM
printf "%s\n" "$3" | sed -E "s/\b(Mr|Mrs|Ms|Dr|Prof|St|Mt|Rev|[A-Z])\. /\1.\x01/g; s/([.!?]) +([[:upper:][:digit:]\"])/\1\n\2/g; s/\x01/ /g" | while IFS= read -r s; do
    [ -n "$s" ] || continue
    "$2" "$s" -o "$W/a.wav" >/dev/null 2>&1 || continue
    if command -v pw-play >/dev/null; then pw-play "$W/a.wav"; elif command -v paplay >/dev/null; then paplay "$W/a.wav"; else aplay -q "$W/a.wav"; fi || { echo "No program could play the sound." >&2; exit 6; }
done' sh "$ME" "$V" "$T"
E=$?; [ $E -eq 143 ] && exit 0; exit $E
