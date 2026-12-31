#!/bin/sh
# kanti.sh play|stop|save "text"
cd "$(dirname "$0")" || exit 1
C=/System/Library/Frameworks/JavaScriptCore.framework/Versions/Current
JSC="$C/Helpers/jsc"; [ -x "$JSC" ] || JSC="$C/Resources/jsc"
[ -x "$JSC" ] || { echo "This Mac has no jsc: Kanti needs macOS 11 or newer."; exit 1; }
T="${TMPDIR:-/tmp/}kanti-alfred"
stop() { # the one that speaks now, and its player
  old="$(cat "$T.pid" 2>/dev/null)"; rm -f "$T.pid"
  case "$(ps -o command= -p "${old:-0}" 2>/dev/null)" in *kanti.sh*) pkill -P "$old"; kill "$old" ;; esac
  rm -f "$T"-*.wav
}
case "$1" in
  stop) stop ;;
  save) mkdir -p "$HOME/Desktop"; "$JSC" say.js -- . "$HOME/Desktop/Kanti $(date '+%Y-%m-%d %H.%M.%S').wav" "$2" ;;
  play) stop; [ -n "$2" ] || exit 0
    echo $$ > "$T.pid"
    "$JSC" say.js -- . play "$2" "$T-$$" > "$T-$$.list" 2>&1 & maker=$!
    n=1
    while :; do # plays each piece as soon as it is made
      f="$(sed -n ${n}p "$T-$$.list")"
      if [ -n "$f" ]; then
        [ -f "$f" ] || { echo "$f"; break; }
        afplay "$f"; rm -f "$f"; n=$((n + 1))
      elif kill -0 $maker 2>/dev/null; then sleep 0.05
      elif [ -z "$(sed -n ${n}p "$T-$$.list")" ]; then break; fi
    done
    rm -f "$T-$$.list" "$T.pid" ;;
esac
