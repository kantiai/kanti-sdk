#!/bin/sh
# Opens the IDE with the plugin, selects a comment, opens the right-click menu and the settings page.
set -eu
OUT="$(CDPATH= cd -- "$1" && pwd)"
cat > /tmp/coffee/src/Coffee.java <<'J'
public class Coffee {
    // Your parcel is next to the plant. The coffee is on the table.
    int cups = 3;

    /** Turn left at the next street, then walk ten minutes. */
    String route(int minutes) {
        return "Arrive in " + minutes + " minutes";
    }

    int spare() {
        return cups - 1;
    }
}
J
export DISPLAY=:9; Xvfb :9 -screen 0 1280x800x24 > /dev/null 2>&1 & sleep 2; openbox > /dev/null 2>&1 & sleep 1
gradle runIde -PideVersion=2024.3.5 --console=plain --args="/tmp/coffee /tmp/coffee/src/Coffee.java" > "$OUT/ide.log" 2>&1 & G=$!
for i in $(seq 200); do sleep 3; xdotool search --name "coffee" > /dev/null 2>&1 && break; kill -0 $G || { tail -30 "$OUT/ide.log"; exit 1; }; done; sleep 45
W=$(xdotool search --name "coffee" | tail -1); xdotool windowactivate $W || true; xdotool windowsize $W 1280 780 || true; sleep 5
import -window root "$OUT/1-open.png"
xdotool key ctrl+g; sleep 2; xdotool type "2:8"; xdotool key Return; sleep 1; xdotool key shift+End; sleep 1; import -window root "$OUT/2-select.png"
xdotool mousemove 800 136 click 3; sleep 4; import -window root "$OUT/3-menu.png"; xdotool key Escape; sleep 1
xdotool key ctrl+shift+a; sleep 3; xdotool type --delay 80 "Kanti"; sleep 4; import -window root "$OUT/4-actions.png"
xdotool key Escape Escape Escape; sleep 1; xdotool key ctrl+alt+s; sleep 6; xdotool type "Kanti"; sleep 4; import -window root "$OUT/5-settings.png"
kill $G || true
