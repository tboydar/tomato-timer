#!/usr/bin/env python3
"""產生階段結束用的鐘聲 assets/sounds/bell.wav（純 stdlib，無需額外依賴）。"""

import math
import struct
import sys
import wave

SR = 44100
DURATION = 1.2


def main(out_path: str) -> None:
    total = int(SR * DURATION)
    frames = bytearray()
    for i in range(total):
        t = i / SR
        env = math.exp(-3.0 * t)  # 鐘聲整體衰減
        attack = math.exp(-20.0 * t)  # 敲擊瞬間的高頻
        value = (
            0.55 * env * math.sin(2 * math.pi * 880 * t)
            + 0.30 * env * math.sin(2 * math.pi * 1174.66 * t)
            + 0.25 * attack * math.sin(2 * math.pi * 1760 * t)
        )
        value = max(-1.0, min(1.0, value))
        frames += struct.pack('<h', int(value * 32767 * 0.8))
    with wave.open(out_path, 'wb') as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SR)
        wav.writeframes(bytes(frames))
    print(f'written: {out_path} ({total} samples)')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit('usage: make_bell.py <output.wav>')
    main(sys.argv[1])
