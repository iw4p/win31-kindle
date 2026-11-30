#!/bin/sh
# Copy the built bundle + your Windows C: folder + scripts to a jailbroken
# Kindle over SSH, into /mnt/us/win31, and add the "Windows 3.1" launcher to
# /mnt/us/documents. Touches nothing else.
#
#   tools/deploy.sh <ssh target, e.g. root@192.168.1.50> [ssh port, default 2222]
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
TARGET=${1:?usage: tools/deploy.sh root@<kindle-ip> [port]}
PORT=${2:-2222}
DIST="$HERE/dist/win31"
[ -x "$DIST/bin/dosbox" ] || { echo "error: run the build first (see README)"; exit 1; }
[ -f "$DIST/c/WINDOWS/WIN.COM" ] || { echo "error: install Windows first: tools/install-windows.sh <disks>"; exit 1; }

STAGE=$(mktemp -d); trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/win31" "$STAGE/documents"
cp -R "$DIST/." "$STAGE/win31/"
cp "$HERE/kindle/win31/start.sh" "$HERE/kindle/win31/stop.sh" "$HERE/kindle/win31/dosbox.conf" "$STAGE/win31/"
cp "$HERE/kindle/documents/Windows 3.1.sh" "$STAGE/documents/"
COPYFILE_DISABLE=1 tar czf "$STAGE/upload.tgz" -C "$STAGE" win31 documents
echo "Uploading $(du -h "$STAGE/upload.tgz" | cut -f1) to $TARGET ..."
# Upload to a file first; streaming straight into tar over the Kindle's Wi-Fi
# was unreliable.
ssh -p "$PORT" "$TARGET" 'cat > /mnt/us/win31-upload.tgz' < "$STAGE/upload.tgz"
ssh -p "$PORT" "$TARGET" '
  [ -f /mnt/us/win31/stop.sh ] && sh /mnt/us/win31/stop.sh >/dev/null 2>&1
  cd /mnt/us && tar xzf win31-upload.tgz && rm win31-upload.tgz && echo "installed to /mnt/us/win31"'
echo "Open your Kindle library and tap \"Windows 3.1\"."
