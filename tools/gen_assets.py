"""Generate app icon (PNG) dan bunyi selesai (WAV) secara programatis.

Dipakai karena proyek belum memiliki aset grafis/audio.
Jalankan: python3 tools/gen_assets.py
"""
import math
import struct
import wave
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ICON_PATH = ROOT / "assets" / "icon" / "app_icon.png"
SOUND_PATH = ROOT / "assets" / "sounds" / "ding.wav"


# ---------------------------------------------------------------- icon
def _chunk(tag: bytes, data: bytes) -> bytes:
    return (struct.pack(">I", len(data)) + tag + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))


def _write_png(path: Path, size: int, px) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = b""
    for y in range(size):
        raw += b"\x00" + b"".join(struct.pack("BBBB", *px(x, y, size)) for x in range(size))
    ihdr = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    png = (b"\x89PNG\r\n\x1a\n" + _chunk(b"IHDR", ihdr)
           + _chunk(b"IDAT", zlib.compress(raw, 9)) + _chunk(b"IEND", b""))
    path.write_bytes(png)


def _lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def icon_pixel(x, y, size):
    u, v = x / size, y / size
    cx, cy = 0.5, 0.56
    # latar gelap dengan gradasi radial halus
    d_bg = math.hypot(u - 0.5, v - 0.45)
    base = _lerp((24, 27, 34), (12, 13, 18), min(1.0, d_bg * 1.4))
    # lingkaran ring progress (donut) di sekeliling timer
    d_ring = abs(math.hypot(u - cx, v - cy) - 0.335)
    ring = (216, 90, 74)  # aksen tomat
    # badan tomat
    ex, ey = (u - cx) / 0.235, (v - cy) / 0.205
    in_tomato = ex * ex + ey * ey <= 1.0
    # daun di puncak
    leaf_dx, leaf_dy = u - 0.5, v - 0.315
    leaf = (leaf_dx / 0.13) ** 2 + (leaf_dy / 0.045) ** 2 <= 1.0
    gx, gy = u - 0.43, v - 0.47
    highlight = (gx / 0.055) ** 2 + (gy / 0.085) ** 2 <= 1.0 and in_tomato

    if leaf:
        return (*_lerp(base, (52, 168, 92), 0.95), 255)
    if in_tomato:
        shade = max(0.0, 1.0 - math.hypot(ex, ey) * 0.55)
        col = _lerp((150, 42, 34), (224, 92, 74), 0.35 + 0.65 * shade)
        if highlight:
            col = _lerp(col, (255, 205, 190), 0.75)
        return (*col, 255)
    if d_ring <= 0.028:
        return (*ring, 255)
    return (*base, 255)


# ---------------------------------------------------------------- sound
def write_ding(path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    rate = 44100
    dur = 1.1
    n = int(rate * dur)
    frames = bytearray()
    for i in range(n):
        t = i / rate
        env = math.exp(-3.2 * t)
        sig = (math.sin(2 * math.pi * 880 * t)
               + 0.55 * math.sin(2 * math.pi * 1320 * t)
               + 0.25 * math.sin(2 * math.pi * 1760 * t))
        val = max(-1.0, min(1.0, sig * env * 0.5))
        frames += struct.pack("<h", int(val * 32767))
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(bytes(frames))


if __name__ == "__main__":
    _write_png(ICON_PATH, 1024, icon_pixel)
    write_ding(SOUND_PATH)
    print(f"icon  -> {ICON_PATH}")
    print(f"sound -> {SOUND_PATH}")
