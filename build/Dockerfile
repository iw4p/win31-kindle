# Builds DOSBox 0.74-3 (Kindle patches) + SDL2 2.28.5 (8-bit gray X11 patch)
# for 32-bit ARM hard-float (armv7, musl) and exports a self-contained folder.
#
#   docker buildx build --platform linux/arm/v7 -f build/Dockerfile \
#       --output type=local,dest=dist .
#
# On x86/arm64 hosts this runs under QEMU and takes a while (~30-60 min).

FROM alpine:3.20 AS build
RUN apk add --no-cache build-base linux-headers curl patch \
      sdl12-compat-dev libpng-dev zlib-dev \
      libx11-dev libxext-dev libxrandr-dev libxi-dev libxcursor-dev \
      libxfixes-dev libxscrnsaver-dev libxrender-dev

WORKDIR /src
COPY patches /patches

# --- SDL2 with the 8-bit gray framebuffer patch --------------------------------
RUN curl -fsSL -o sdl2.tgz https://github.com/libsdl-org/SDL/releases/download/release-2.28.5/SDL2-2.28.5.tar.gz \
 && echo "332cb37d0be20cb9541739c61f79bae5a477427d79ae85e352089afdaf6666e4  sdl2.tgz" | sha256sum -c - \
 && tar xzf sdl2.tgz && cd SDL2-2.28.5 && patch -p1 < /patches/sdl2-2.28.5-kindle-gray.patch
RUN cd SDL2-2.28.5 && ./configure --prefix=/usr --disable-static \
      --disable-alsa --disable-pulseaudio --disable-pipewire --disable-jack --disable-sndio \
      --disable-esd --disable-arts --disable-nas --disable-oss --disable-libsamplerate \
      --disable-video-wayland --disable-video-kmsdrm --disable-video-opengl --disable-video-opengles \
      --disable-video-opengles1 --disable-video-opengles2 --disable-video-vulkan --disable-video-rpi \
      --disable-video-vivante --disable-libudev --disable-dbus --disable-ime --disable-ibus \
      --disable-fcitx --disable-hidapi --disable-joystick --disable-haptic --disable-sensor \
      --enable-video-x11 --enable-x11-shared \
      CFLAGS="-O2 -march=armv7-a -mfpu=neon-vfpv4 -mfloat-abi=hard" > /tmp/sdl2-configure.log \
 && make -j"$(nproc)" > /tmp/sdl2-make.log

# --- DOSBox 0.74-3 with touch / title / fill-screen / keep-on-top / rotation ---
RUN curl -fsSL -o dosbox.tgz "https://sourceforge.net/projects/dosbox/files/dosbox/0.74-3/dosbox-0.74-3.tar.gz/download" \
 && echo "c0d13dd7ed2ed363b68de615475781e891cd582e8162b5c3669137502222260a  dosbox.tgz" | sha256sum -c - \
 && tar xzf dosbox.tgz && cd dosbox-0.74-3 && patch -p1 < /patches/dosbox-0.74-3-kindle.patch
RUN cd dosbox-0.74-3 && ./configure --disable-opengl --disable-alsa-midi \
      CXXFLAGS="-O2 -march=armv7-a -mfpu=neon-vfpv4 -mfloat-abi=hard -fpermissive -Wno-narrowing" \
      > /tmp/dosbox-configure.log \
 && make -j"$(nproc)" > /tmp/dosbox-make.log 2>&1 || (grep -E "error" /tmp/dosbox-make.log; false)

# --- Collect a self-contained bundle: binary, musl loader, libraries, locale ---
RUN set -e; O=/out/win31; mkdir -p $O/bin $O/lib $O/share/X11/locale $O/licenses; \
    cp dosbox-0.74-3/src/dosbox $O/bin/ && strip $O/bin/dosbox; \
    cp -L SDL2-2.28.5/build/.libs/libSDL2-2.0.so.0 $O/lib/ && strip $O/lib/libSDL2-2.0.so.0; \
    for l in $(ldd $O/bin/dosbox | awk '/=>/{print $3}') \
             /usr/lib/libX11.so.6 /usr/lib/libXext.so.6 /usr/lib/libXcursor.so.1 /usr/lib/libXi.so.6 \
             /usr/lib/libXfixes.so.3 /usr/lib/libXrandr.so.2 /usr/lib/libXss.so.1 /usr/lib/libXrender.so.1 \
             /usr/lib/libX11-xcb.so.1; do \
      for d in $l $(ldd $l 2>/dev/null | awk '/=>/{print $3}'); do \
        case "$d" in */libSDL2-2.0.so.0) continue;; esac; \
        cp -L -n "$d" $O/lib/ 2>/dev/null || true; done; done; \
    cp -L /lib/ld-musl-armhf.so.1 $O/lib/; \
    cd /usr/share/X11/locale && cp -R locale.dir locale.alias compose.dir C en_US.UTF-8 $O/share/X11/locale/; \
    cp /src/dosbox-0.74-3/COPYING $O/licenses/DOSBox-COPYING; \
    cp /src/SDL2-2.28.5/LICENSE.txt $O/licenses/SDL2-LICENSE.txt; \
    for f in $O/lib/*; do \
      src=$(ls /usr/lib/$(basename $f) /lib/$(basename $f) 2>/dev/null | head -1); [ -n "$src" ] || continue; \
      pkg=$(apk info -q -W "$src" 2>/dev/null | sed -n 's/.* is owned by \(.*\)-[0-9][^-]*-r[0-9]*$/\1/p' | head -1); \
      [ -n "$pkg" ] && [ -d /usr/share/licenses/$pkg ] && mkdir -p $O/licenses/$pkg && cp -R /usr/share/licenses/$pkg/. $O/licenses/$pkg/ || true; \
    done; \
    apk info -v 2>/dev/null | sort > $O/licenses/alpine-3.20-packages.txt; \
    ls -la $O/lib $O/licenses

FROM scratch AS export
COPY --from=build /out/ /
