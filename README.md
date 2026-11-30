# Windows 3.1 on a Kindle

Windows 3.1 running in DOSBox on a jailbroken **Kindle 11th gen (2024)**:
full screen, landscape, on the e-ink display, and you click by tapping the
screen. You launch it from the Kindle library like a book.

<p align="center">
  <img src="assets/demo.gif" width="320" alt="Tapping the Windows 3.1 book in the Kindle library, then using Program Manager, Notepad and Calendar by touch">
  &nbsp;
  <img src="assets/kindle-landscape.jpg" width="420" alt="A Kindle in landscape showing the Windows 3.1 startup screen on e-ink">
</p>

This repo does **not** contain Windows. You bring your own Windows 3.1 setup
floppy images, and a script installs them unattended.

## What you need

- A jailbroken Kindle with SSH access and **hard-float firmware** (5.16.3 or
  later). Tested only on the Kindle 11th gen (2024, firmware 5.19.2). Other
  models will likely work, since the scripts read the screen size at runtime,
  but they haven't been tried.
- Docker with `buildx` on your computer (macOS or Linux, x86-64 or arm64).
- The six Windows 3.1 setup floppies as 1.44 MB disk images (`*.img`).

## Quick start

```bash
# 1. Build DOSBox + SDL2 for the Kindle (armv7, emulated: ~30-60 min)
docker buildx build --platform linux/arm/v7 -f build/Dockerfile --output type=local,dest=dist .

# 2. Install Windows 3.1 from your own floppy images into dist/win31/c
tools/install-windows.sh ~/path/to/your/win31-disks

# 3. Copy everything to the Kindle (only writes /mnt/us/win31 and one launcher)
tools/deploy.sh root@<kindle-ip> 2222
```

Then tap **Windows 3.1** in your Kindle library. To quit, use
**File → Exit Windows** inside Windows, or tap the launcher again, or run
`sh /mnt/us/win31/stop.sh` over SSH. `tools/capture.sh root@<kindle-ip>`
saves a PNG of whatever is on the e-ink screen.

Settings are in `/mnt/us/win31/start.sh`: `DOSBOX_ROTATE=cw` (landscape,
turn the Kindle left), `ccw` (turn it right), or remove the line for portrait.

## How it works

<img src="assets/kindle-portrait-framebuffer.png" width="320" align="right" alt="Program Manager on the Kindle, captured from the framebuffer (early portrait build)">

Nothing on the Kindle's root filesystem is touched. Everything lives in
`/mnt/us/win31`: a DOSBox binary, the musl dynamic loader, and every library it
needs, started as
`lib/ld-musl-armhf.so.1 --library-path lib bin/dosbox`. No chroot, no mounts.
The Kindle's own glibc (2.20) is too old for modern binaries, so this way
nothing depends on it.

The interesting parts are the quirks of the Kindle's X11 setup:

**The X server is 8-bit StaticGray only.** The Kindle's Xorg (`mtk` driver)
offers a single 8-bit grayscale visual. Stock SDL2 refuses it ("Couldn't find
matching render driver"). The [SDL2 patch](patches/sdl2-2.28.5-kindle-gray.patch)
makes the X11 backend accept gray visuals while telling the rest of SDL the
window is ordinary 32-bit RGB. On each present it converts to luminance,
compares against what was last sent, and `XPutImage`s only the bounding box
of pixels that actually changed. That matters on e-ink: moving the mouse
refreshes a few dozen pixels, not the whole panel.

**The window manager only shows windows with an Amazon-style title.** It wants
names like `L:A_N:application_ID:<app-id>_PC:N_O:U`. DOSBox sets this title
before its window is ever mapped, from `DOSBOX_WINTITLE`. Musl's libX11 also
needs its locale data bundled (`XLOCALEDIR`). Without it, SDL silently sets
*no* title, and the window manager ignores the window.

**It keeps your window at the size you first asked for.** DOSBox asks for
640×480, so it resizes its own X window to the root window size. sdl12-compat
then scales the picture.

**It ignores raise requests.** Launched from the library, the home screen app
stays stacked on top ("Opening…"). `XRaiseWindow` and restacking do nothing.
Unmapping and re-mapping the window does work, so DOSBox watches the stacking
order and remaps itself if another *application* window covers it. It never
goes above system layers like the status bar, keyboard or screensaver.

**There's no screen rotation.** The display driver has no RandR rotation, and
the window manager's `orientationLock` doesn't rotate X. So DOSBox renders
640×480 into a side buffer and copies only the changed scanlines into a
480×640 surface, turned 90°. Conveniently, 480×640 scales by exactly 2.575×
to 1236×1648, so the picture fills the whole panel.

**Touch → mouse.** Windows 3.1 talks to the PS/2 mouse through the BIOS, using
relative motion only, and a touchscreen is absolute. The
[DOSBox patch](patches/dosbox-0.74-3-kindle.patch) reads the real pointer
position from X (`XQueryPointer`), undoes the letterbox and rotation, and
turns each tap into exact PS/2 packets. On the first tap (or after 3 s idle)
it "slams" the cursor into the top-left corner, where Windows clamps it, so it
knows exactly where the cursor is. Then it moves to the target in steps of at
most 200 mickeys, so no packet overflows, and only then sends the button
press. Windows' mouse acceleration is switched off by the installer, so one
mickey is one pixel. Taps land where your finger is, and double-tap works.

**Unattended install.** Windows 3.1 Setup installs happily from one directory
holding the contents of all six disks, and supports a batch answer file
(`SETUP /H`). `tools/install-windows.sh` does that in Docker with
dosbox-staging and Xvfb, then applies the Kindle tweaks to `WIN.INI` and
`PROGMAN.INI`.

## Layout

| Path | What |
|---|---|
| `patches/dosbox-0.74-3-kindle.patch` | touch input, window title, fill-screen, keep-on-top, rotation |
| `patches/sdl2-2.28.5-kindle-gray.patch` | 8-bit gray X11 framebuffer for SDL2 |
| `build/Dockerfile` | reproducible armv7/musl build from the official source tarballs (checksums pinned) |
| `build/collect-licenses.sh` | copies the license notice of every bundled library into the build |
| `kindle/win31/` | `start.sh`, `stop.sh`, `dosbox.conf` installed to `/mnt/us/win31` |
| `kindle/documents/Windows 3.1.sh` | the library launcher (a "scriptlet" with an embedded cover) |
| `tools/` | Windows installer, deploy and screen-capture scripts |

## Licenses

- This repo's scripts and the DOSBox patch are under **GPL-2.0-or-later**
  (see `LICENSE`), like DOSBox itself.
- The SDL2 patch is offered under the **zlib license**, like SDL.
- The built bundle includes DOSBox (GPL-2.0), SDL2 and sdl12-compat (zlib),
  X11 client libraries (MIT/X11), musl (MIT), libstdc++/libgcc (GPL-3.0 with
  the GCC Runtime Library Exception), libpng, zlib, libbsd and libmd from
  Alpine Linux 3.20. Their license texts are copied into
  `dist/win31/licenses/` by the build.
- **Windows 3.1 is Microsoft's software and is not included or distributed
  here.** Use your own copy.

Not affiliated with Amazon, Microsoft or the DOSBox team. Kindle is a
trademark of Amazon; Windows is a trademark of Microsoft. Jailbreaking your
Kindle is at your own risk.
