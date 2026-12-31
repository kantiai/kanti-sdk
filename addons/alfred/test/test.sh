#!/bin/sh
# Unpacks the finished workflow and runs what Alfred runs, on a Mac.
set -eu
R="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"; W="$(mktemp -d)"; cd "$W"
unzip -q "$R/dist/Kanti-Tiny.alfredworkflow"; plutil -lint info.plist
JSC=/System/Library/Frameworks/JavaScriptCore.framework/Versions/Current/Helpers/jsc
i=0
while IFS= read -r line; do i=$((i + 1))
  "$JSC" say.js -- . "$W/a.wav" "$line" > /dev/null; tail -c +45 a.wav > a.pcm; [ "$i $(python3 "$R/test/fnv.py" a.pcm)" = "$(sed -n ${i}p "$R/test/expected.txt")" ] || { echo "sentence $i differs: $line"; exit 1; }
done < "$R/test/sentences.txt"; echo "$i of 50 sentences match, sample for sample"
"$JSC" say.js -- . "$W/b.wav" 'It is 5 °C in Zürich, "really"; $HOME. Yes.' && [ "$(wc -c < b.wav)" -gt 90000 ]
if "$JSC" say.js -- . "$W/c.wav" " ... " >/dev/null; then echo "empty text was accepted"; exit 1; fi
HOME="$W" sh -c 'mkdir Desktop; ./kanti.sh save "Your coffee is ready."'; ls Desktop/*.wav
mkdir bin; printf '#!/bin/sh\necho "$1" >> "%s/played"; exec sleep 1\n' "$W" > bin/afplay; chmod +x bin/afplay; export PATH="$W/bin:$PATH" TMPDIR="$W/"
./kanti.sh play "Your coffee is ready. The train leaves at ten, and the next one leaves an hour later."; [ "$(wc -l < played)" -ge 1 ]; [ -z "$(ls kanti-alfred* 2>/dev/null)" ]
: > played; ./kanti.sh play "$(printf 'This text goes on and on, and it never ends, not even now. %.0s' $(seq 40))" & i=0
until [ "$(wc -l < played)" -ge 2 ]; do i=$((i + 1)); [ $i -lt 60 ]; sleep 1; done; ./kanti.sh stop; n=$(wc -l < played); sleep 2; [ "$(wc -l < played)" = "$n" ]; [ -z "$(ls kanti-alfred* 2>/dev/null)" ]
echo "Alfred workflow: PASS"
