#!/bin/sh
# Grab what is on the Kindle's e-ink screen (read-only) as a PNG.
#   tools/capture.sh <ssh target> [port] [out.png]
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
TARGET=${1:?usage: tools/capture.sh root@<kindle-ip> [port] [out.png]}
PORT=${2:-2222}; OUT=${3:-kindle-screen.png}
GEOM=$(ssh -p "$PORT" "$TARGET" 'cat /sys/class/graphics/fb0/stride; DISPLAY=:0 xwininfo -root | awk "/Width|Height/{print \$2}"' | tr '\n' ' ')
set -- $GEOM
[ $# -eq 3 ] || { echo "error: could not read screen geometry from $TARGET (is the Kindle awake and reachable?)"; exit 1; }
STRIDE=$1; W=$2; H=$3
ssh -p "$PORT" "$TARGET" "dd if=/dev/fb0 bs=$STRIDE count=$H 2>/dev/null" > "$OUT.raw"
python3 -I "$HERE/gray2png.py" raw "$OUT.raw" "$OUT" "$W" "$H" "$STRIDE"
rm -f "$OUT.raw"
