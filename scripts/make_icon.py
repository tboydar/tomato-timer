#!/usr/bin/env python3
"""產生可愛的蕃茄鐘 app icon（純 stdlib，無需 Pillow）。

繪製 2048x2048 再縮樣到 1024x1024，輸出 RGBA PNG：
  assets/icon/icon-1024.png
"""

import math
import struct
import zlib

BIG = 2048
OUT = 1024


# ---------- 幾何工具 ----------

def rounded_rect_dist(px, py, cx, cy, hw, hh, r):
    """點到圓角矩形的帶符號距離（外正內負）。"""
    qx = abs(px - cx) - (hw - r)
    qy = abs(py - cy) - (hh - r)
    outside = math.hypot(max(qx, 0), max(qy, 0))
    inside = min(max(qx, qy), 0)
    return outside + inside - r


def in_rotated_rect(px, py, cx, cy, hw, hh, angle):
    cos_a, sin_a = math.cos(-angle), math.sin(-angle)
    dx, dy = px - cx, py - cy
    lx = dx * cos_a - dy * sin_a
    ly = dx * sin_a + dy * cos_a
    return abs(lx) <= hw and abs(ly) <= hh


def lerp(a, b, t):
    return a + (b - a) * t


def mix(c1, c2, t):
    return tuple(int(round(lerp(c1[i], c2[i], t))) for i in range(3))


# ---------- 調色盤 ----------

BG_TOP = (255, 249, 243)
BG_BOTTOM = (255, 236, 229)
TOMATO_TOP = (255, 93, 79)
TOMATO_BOTTOM = (198, 40, 40)
LEAF_A = (67, 160, 71)
LEAF_B = (46, 125, 50)
STEM = (56, 111, 47)
INK = (62, 39, 35)
BLUSH = (255, 138, 128)


def pixel(x, y):
    """回傳 (r, g, b, a)，座標系 2048x2048。"""
    # 背景圓角方塊
    bg_dist = rounded_rect_dist(x, y, BIG / 2, BIG / 2, BIG / 2 - 56, BIG / 2 - 56, 300)
    if bg_dist > 2:
        return (0, 0, 0, 0)
    bg_t = max(0.0, min(1.0, y / BIG))
    r, g, b = mix(BG_TOP, BG_BOTTOM, bg_t)

    # 蕃茄本體
    tcx, tcy, tr = 1024.0, 1120.0, 620.0
    d_tomato = math.hypot(x - tcx, y - tcy)
    if d_tomato < tr:
        shade = max(0.0, min(1.0, (y - (tcy - tr)) / (2 * tr)))
        r, g, b = mix(TOMATO_TOP, TOMATO_BOTTOM, shade ** 0.9)
        if d_tomato > tr * 0.94:  # 邊緣微暗，更立體
            r, g, b = mix((r, g, b), (150, 25, 25), 0.35)

    # 高光
    hd = ((x - 790) / 240) ** 2 + ((y - 730) / 150) ** 2
    if hd < 1:
        a = 0.4 * (1 - hd)
        r, g, b = int(lerp(r, 255, a)), int(lerp(g, 255, a)), int(lerp(b, 255, a))

    # 葉萼：五片尖葉
    for i, ang in enumerate((-0.85, -0.42, 0.0, 0.42, 0.85)):
        tip_x = 1024 + math.sin(ang) * 300
        tip_y = 600 - math.cos(ang) * 265
        if in_rotated_rect(x, y, (1024 + tip_x) / 2, (598 + tip_y) / 2,
                           62, math.hypot(tip_x - 1024, tip_y - 598) / 2,
                           ang):
            r, g, b = LEAF_A if i % 2 == 0 else LEAF_B

    # 莖
    if in_rotated_rect(x, y, 1024, 470, 24, 90, 0):
        r, g, b = STEM

    # 臉：眼睛 + 眼中高光
    for ex in (872, 1176):
        if math.hypot(x - ex, y - 1165) < 42:
            r, g, b = INK
        if math.hypot(x - (ex - 13), y - 1152) < 14:
            r, g, b = (255, 255, 255)

    # 嘴巴：圓弧笑
    mcx, mcy, mr = 1024.0, 1205.0, 96.0
    dd = math.hypot(x - mcx, y - mcy)
    ang = math.atan2(y - mcy, x - mcx)
    if abs(dd - mr) < 13 and 0.35 < ang < math.pi - 0.35:
        r, g, b = INK

    # 腮紅
    for bx in (770, 1278):
        bd = math.hypot(x - bx, y - 1280)
        if bd < 58:
            a = 0.55 * (1 - bd / 58)
            r, g, b = int(lerp(r, BLUSH[0], a)), int(lerp(g, BLUSH[1], a)), int(lerp(b, BLUSH[2], a))

    return (r, g, b, 255)


def main():
    print('繪製 2048x2048 超取樣...')
    big = bytearray(BIG * BIG * 4)
    for y in range(BIG):
        row = y * BIG * 4
        for x in range(BIG):
            r, g, b, a = pixel(x, y)
            i = row + x * 4
            big[i:i + 4] = bytes((r, g, b, a))

    # 2x2 平均降樣到 1024
    print('降樣到 1024x1024...')
    small = bytearray(OUT * OUT * 4)
    for oy in range(OUT):
        for ox in range(OUT):
            sr = sg = sb = sa = 0
            for dy in (0, 1):
                for dx in (0, 1):
                    i = ((oy * 2 + dy) * BIG + (ox * 2 + dx)) * 4
                    sr += big[i]
                    sg += big[i + 1]
                    sb += big[i + 2]
                    sa += big[i + 3]
            j = (oy * OUT + ox) * 4
            small[j:j + 4] = bytes((sr // 4, sg // 4, sb // 4, sa // 4))

    # PNG（RGBA8）
    def chunk(tag, data):
        return (struct.pack('>I', len(data)) + tag + data +
                struct.pack('>I', zlib.crc32(tag + data) & 0xFFFFFFFF))

    ihdr = struct.pack('>IIBBBBB', OUT, OUT, 8, 6, 0, 0, 0)
    raw = b''.join(
        b'\x00' + bytes(small[y * OUT * 4:(y + 1) * OUT * 4]) for y in range(OUT)
    )
    png = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', ihdr) +
           chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))
    out_path = 'assets/icon/icon-1024.png'
    with open(out_path, 'wb') as f:
        f.write(png)
    print(f'written: {out_path} ({len(png)} bytes)')


if __name__ == '__main__':
    main()
