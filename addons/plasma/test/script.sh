#!/bin/bash
# The part that speaks, without the widget: text with quotes and new lines, Stop, and the answers for nothing to read.
set -eu
L="$(dirname "$0")/../package/contents/bin/listen.sh"
now() { date +%s%N; }
S=$(now); sh "$L" text "It's \"ready\"; \$HOME is not read as a command."; T=$((($(now) - S) / 1000000)); [ $T -gt 1500 ]
E=0; sh "$L" text "  ... " || E=$?; [ $E = 3 ]
S=$(now); (sleep 1; sh "$L" stop) & sh "$L" text "This is a long sentence that nobody will hear to its end, because Stop is pressed one second after it begins. This one is never heard."; T=$((($(now) - S) / 1000000)); echo "stopped after $T ms"; [ $T -lt 2500 ]
printf '' | xclip -i -selection primary; E=0; sh "$L" selection || E=$?; [ $E = 3 ]
echo "script: PASS"
