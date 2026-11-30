#!/bin/sh
# Runs inside the installer container. /disks = floppy images (ro), /c = target.
set -eu
apk add --no-cache -q dosbox-staging mtools xvfb sed mesa-dri-gallium >/dev/null

# 1. Copy every file from all setup disks into one folder. Windows 3.1 Setup
#    happily installs from a single directory instead of swapping floppies.
mkdir -p /c/INSTALL
n=0
for img in $(ls /disks/*.img /disks/*.IMG /disks/*.ima /disks/*.IMA 2>/dev/null | sort); do
  mcopy -n -o -i "$img" "::/*" /c/INSTALL/ && n=$((n+1))
done
[ -f /c/INSTALL/SETUP.EXE ] || { echo "error: no SETUP.EXE found on the disk images"; exit 1; }
echo "copied $n disk images ($(ls /c/INSTALL | wc -l) files)"

# 2. Batch-mode answers for SETUP /H (CRLF line endings).
printf '%s\r\n' '[sysinfo]' 'showsysinfo=no' '' '[configuration]' \
  'machine = ibm_compatible' 'display = vga' 'mouse = ps2mouse' \
  'keyboard = t4s0enha' 'language = enu' 'kblayout = nodll' '' \
  '[windir]' 'c:\windows' '' '[userinfo]' '"Kindle User"' '' \
  '[dontinstall]' 'readmes' '' \
  '[endinstall]' 'configfiles = save' 'endopt = exit' > /c/WIN.SHH

cat > /tmp/setup.conf <<'CONF'
[sdl]
output=texture
texture_renderer=software
[dosbox]
machine=svga_s3
memsize=16
[cpu]
core=auto
cputype=386
cycles=max
[mixer]
nosound=true
[speaker]
pcspeaker=false
[sblaster]
sbtype=none
[mouse]
mouse_capture=nomouse
[autoexec]
mount c /c
c:
cd \INSTALL
SETUP /H:C:\WIN.SHH
exit
CONF

# 3. Run Setup headless (dosbox-staging needs an X display -> Xvfb).
Xvfb :9 -screen 0 1024x768x24 +extension GLX >/dev/null 2>&1 &
sleep 2
DISPLAY=:9 SDL_RENDER_DRIVER=software timeout 1200 \
  dosbox -conf /tmp/setup.conf -noprimaryconf -nolocalconf >/tmp/setup.log 2>&1 || true
[ -f /c/WINDOWS/WIN.COM ] || { echo "error: Setup did not finish"; tail -20 /tmp/setup.log; exit 1; }

# 4. Kindle tweaks: no mouse acceleration (taps map 1:1), slower double-click
#    for e-ink, slow caret blink, Program Manager maximized.
cd /c/WINDOWS
sed -i 's/^DoubleClickSpeed=.*\r$/DoubleClickSpeed=900\r\nMouseSpeed=0\r\nMouseThreshold1=0\r\nMouseThreshold2=0\r\nMouseTrails=0\r/; s/^CursorBlinkRate=.*\r$/CursorBlinkRate=1200\r/' WIN.INI
sed -i 's/^Window=.*\r$/Window=0 0 640 480 3\r/' PROGMAN.INI
grep -q '^MouseSpeed=0' WIN.INI || printf '[windows]\r\nMouseSpeed=0\r\n' >> WIN.INI

rm -rf /c/INSTALL /c/WIN.SHH
echo "installed: $(ls /c/WINDOWS | wc -l) files in WINDOWS, $(du -sh /c | cut -f1) total"
