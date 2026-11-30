"""Convert an 8-bit gray image to PNG.
Usage: gray2png.py xwd IN.xwd OUT.png [scale]      (X window dump, applies colormap)
       gray2png.py raw IN.raw OUT.png W H STRIDE [scale]   (e.g. Kindle /dev/fb0 dump)"""
import struct, sys, zlib

def write_png(path, w, h, rows):
    raw = b"".join(b"\x00" + r for r in rows)
    def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 0, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))

def downscale(w, h, rows, s):
    if s <= 1: return w, h, rows
    return w // s, h // s, [bytes(r[x] for x in range(0, (w // s) * s, s)) for r in rows[0:(h // s) * s:s]]

mode, src, dst = sys.argv[1:4]
data = open(src, "rb").read()
if mode == "xwd":
    hdr = struct.unpack(">25I", data[:100])
    hsize, depth, w, h, bpl, ncolors = hdr[0], hdr[3], hdr[4], hdr[5], hdr[12], hdr[19]
    assert depth == 8, depth
    lut = list(range(256))
    for i in range(ncolors):
        pix, r, g, b = struct.unpack(">IHHH", data[hsize + i * 12: hsize + i * 12 + 10])
        if pix < 256: lut[pix] = g >> 8
    off = hsize + ncolors * 12
    tbl = bytes(lut)
    rows = [data[off + y * bpl: off + y * bpl + w].translate(tbl) for y in range(h)]
    scale = int(sys.argv[4]) if len(sys.argv) > 4 else 1
else:
    w, h, stride = map(int, sys.argv[4:7])
    rows = [data[y * stride: y * stride + w] for y in range(h)]
    scale = int(sys.argv[7]) if len(sys.argv) > 7 else 1
w, h, rows = downscale(w, h, rows, scale)
write_png(dst, w, h, rows)
print(f"{dst}: {w}x{h}")
