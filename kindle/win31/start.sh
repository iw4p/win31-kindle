#!/bin/sh
# Start Windows 3.1 (DOSBox) on the Kindle's X display. Usage: sh /mnt/us/win31/start.sh
D=/mnt/us/win31
if [ -f "$D/dosbox.pid" ] && kill -0 "$(cat "$D/dosbox.pid")" 2>/dev/null; then
  echo "already running (pid $(cat "$D/dosbox.pid"))"; exit 0
fi
mkdir -p "$D/home" "$D/capture"
export DISPLAY=:0
export HOME="$D/home"
export LC_ALL=C
export XLOCALEDIR="$D/share/X11/locale"
export SDL_VIDEODRIVER=x11
export SDL_RENDER_DRIVER=software
export SDL_AUDIODRIVER=dummy
export SDL12COMPAT_OPENGL_SCALING=0
# Title in the Kindle window manager's naming scheme, so it maps our window
export DOSBOX_WINTITLE='L:A_N:application_ID:com.dosbox.win31_PC:N_O:U'
# Taps on the screen click exactly where you touch (patched DOSBox)
export DOSBOX_TOUCH=1
# Grow the window to the whole screen (the Kindle WM keeps it at 640x480)
export DOSBOX_FILLSCREEN=1
# Landscape: rotate the picture 90 degrees (cw or ccw; empty = portrait)
export DOSBOX_ROTATE=cw
cd "$D"
# Detach fully (own session, no stdin) so a launcher (scriptlet) isn't kept waiting
SETSID=$(command -v setsid)
$SETSID "$D/lib/ld-musl-armhf.so.1" --library-path "$D/lib" "$D/bin/dosbox" \
  -conf "$D/dosbox.conf" </dev/null >"$D/dosbox.log" 2>&1 &
echo $! > "$D/dosbox.pid"
echo "started (pid $!), log: $D/dosbox.log"
