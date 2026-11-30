#!/bin/sh
# Copy the license notice of every library bundled in the Kindle build into
# $1 (e.g. /out/win31/licenses). Alpine doesn't ship most of these files, so
# fetch the upstream source release matching the installed Alpine version
# and extract only its license file(s).
set -eu
DEST=$1; mkdir -p "$DEST"; T=$(mktemp -d)

# installed version of an Alpine package, without the -rN release suffix
ver() { apk info -e -v "$1" 2>/dev/null | head -1 | sed "s/^$1-//; s/-r[0-9]*\$//"; }

# fetch <alpine-pkg> <url-with-@V@> <license file glob(s) inside the tarball>...
fetch() {
  pkg=$1; url=$2; shift 2
  v=$(ver "$pkg"); [ -n "$v" ] || { echo "license: $pkg not installed"; exit 1; }
  u=$(echo "$url" | sed "s/@V@/$v/g")
  echo "license: $pkg $v <- $u"
  rm -rf "$T/x"; mkdir -p "$T/x"
  curl -fsSL -o "$T/src" "$u"
  tar -xf "$T/src" -C "$T/x"
  mkdir -p "$DEST/$pkg"
  found=0
  for g in "$@"; do
    for f in $(find "$T/x" -maxdepth 2 -type f -name "$g"); do cp "$f" "$DEST/$pkg/"; found=1; done
  done
  [ $found = 1 ] || { echo "license: no $* in $u"; exit 1; }
}

X=https://www.x.org/releases/individual/lib
fetch libx11        "$X/libX11-@V@.tar.xz"        COPYING
fetch libxext       "$X/libXext-@V@.tar.xz"       COPYING
fetch libxcursor    "$X/libXcursor-@V@.tar.xz"    COPYING
fetch libxi         "$X/libXi-@V@.tar.xz"         COPYING
fetch libxfixes     "$X/libXfixes-@V@.tar.xz"     COPYING
fetch libxrandr     "$X/libXrandr-@V@.tar.xz"     COPYING
fetch libxscrnsaver "$X/libXScrnSaver-@V@.tar.xz" COPYING
fetch libxrender    "$X/libXrender-@V@.tar.xz"    COPYING
fetch libxau        "$X/libXau-@V@.tar.xz"        COPYING
fetch libxdmcp      "$X/libXdmcp-@V@.tar.xz"      COPYING
fetch libxcb        "https://xorg.freedesktop.org/archive/individual/lib/libxcb-@V@.tar.xz" COPYING
fetch libbsd        "https://libbsd.freedesktop.org/releases/libbsd-@V@.tar.xz" COPYING
fetch libmd         "https://archive.hadrons.org/software/libmd/libmd-@V@.tar.xz" COPYING
fetch libpng        "https://downloads.sourceforge.net/libpng/libpng-@V@.tar.xz" LICENSE
fetch zlib          "https://zlib.net/fossils/zlib-@V@.tar.gz" LICENSE README
fetch sdl12-compat  "https://github.com/libsdl-org/sdl12-compat/archive/refs/tags/release-@V@.tar.gz" LICENSE.txt
fetch musl          "https://musl.libc.org/releases/musl-@V@.tar.gz" COPYRIGHT

# libstdc++ / libgcc_s: GPL-3.0 with the GCC Runtime Library Exception 3.1
mkdir -p "$DEST/gcc-runtime"
gv=$(ver libstdc++); echo "license: libstdc++/libgcc $gv (GPL-3.0 + GCC Runtime Library Exception)"
for f in COPYING3 COPYING.RUNTIME; do
  curl -fsSL -o "$DEST/gcc-runtime/$f" "https://raw.githubusercontent.com/gcc-mirror/gcc/releases/gcc-${gv%%.*}/$f"
done
rm -rf "$T"
