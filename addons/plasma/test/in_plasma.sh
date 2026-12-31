#!/bin/bash
# The widget in the real Plasma 6 viewer: select text, click the widget, record the sound card. Runs as a normal user in an Arch container.
set -eu
cd "$(dirname "$0")/.."; mkdir -p out; export XDG_RUNTIME_DIR=/tmp/run; mkdir -p -m 700 $XDG_RUNTIME_DIR; eval "$(dbus-launch --sh-syntax)"
pulseaudio --start --exit-idle-time=-1; pactl load-module module-null-sink sink_name=out rate=24000 channels=1 format=s16le; pactl set-default-sink out
export DISPLAY=:9 QT_QPA_PLATFORM=xcb QT_FORCE_STDERR_LOGGING=1 QT_LOGGING_RULES="*.debug=false"; Xvfb :9 -screen 0 1000x640x24 > /dev/null 2>&1 & sleep 2
bash test/script.sh
kpackagetool6 -t Plasma/Applet -i package; kpackagetool6 -t Plasma/Applet -s com.kantiai.listen
pacman -Q plasma-workspace
plasmawindowed com.kantiai.listen > out/viewer.log 2>&1 & sleep 10
import -window root out/1-start.png
W=$(xdotool search --name "Listen" | tail -1); xdotool windowmove $W 400 300; xdotool getwindowgeometry $W # in the middle, so that its own tooltip does not cover it
parec --latency-msec=30 -d out.monitor --raw --format=s16le --rate=24000 --channels=1 > a.raw & R=$!
printf 'Your parcel is next to the plant. The kettle has finished.' | xclip -i -selection primary; sleep 1
xdotool mousemove 480 380; sleep 1; xdotool click 1; sleep 1.5; import -window root out/2-reading.png; sleep 5; import -window root out/3-done.png
xdotool click 1; sleep 1; xdotool click 1; sleep 3 # stopped after a second
xdotool mousedown 1; sleep 1.5; xdotool mouseup 1; sleep 2; import -window root out/4-box.png
kill $R; cat out/viewer.log; python3 test/heard.py a.raw 2
echo "Plasma: PASS"
