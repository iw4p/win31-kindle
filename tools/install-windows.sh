#!/bin/sh
# Install Windows 3.1 from YOUR OWN floppy images into a DOSBox C: folder,
# unattended, inside Docker (runs natively on x86-64 and arm64 hosts).
#
#   tools/install-windows.sh <folder with the 6 floppy images> [output dir]
#
# The folder must contain the six Windows 3.1 setup disks as raw 1.44 MB
# images (*.img / *.ima, any names; they are read in sorted order).
# Output defaults to dist/win31/c. Nothing from Windows is shipped in this repo.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
[ $# -ge 1 ] || { sed -n '2,10p' "$0"; exit 1; }
SRC=$(cd "$1" && pwd)
OUT=${2:-"$HERE/../dist/win31/c"}
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
if [ -n "$(ls -A "$OUT" 2>/dev/null)" ]; then
  echo "error: $OUT is not empty (remove it to reinstall)"; exit 1
fi
echo "Installing Windows 3.1 from $SRC into $OUT (takes a minute or two)..."
docker run --rm -v "$SRC":/disks:ro -v "$OUT":/c -v "$HERE/install":/install:ro \
  alpine:3.22 sh /install/inside.sh
echo "Done: $OUT/WINDOWS"
