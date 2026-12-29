#!/usr/bin/env python3
"""Cuts the interface's sounds (assets/audio/ui/) from the downloaded originals.

    python3 tools/audio/ui_sounds.py <rpg> <paper> <map> <flips> <wood_metal> <ovani> <out>

Each argument but the last is a source's unpacked folder (assets/audio/ui/SOURCES.md);
ovani is the pack's Medieval folder. Needs ffmpeg. Every take starts at its first sound,
ends in a short fade and is levelled to the same loudness, so that the table
(data/screens/ui/interface_sounds.csv) alone says how loud each kind is.
"""
import array
import math
import os
import subprocess
import sys
import wave

RATE = 44100
LOUD_DB = -20.0   # the loudest 100 ms of every take
PEAK_DB = -3.0    # and no sample above this
WINDOW = RATE // 10
FADE_IN = int(RATE * 0.002)
HIGH_PASS_HZ = {"person": 250}  # kind -> what lies below is taken out

# take -> its layers, each (source, file, seconds kept, gain dB, delay s)
CUTS = {
    "button_1": [("wm", "wood_hit_06.ogg", 0.11, 0, 0)],
    "button_2": [("wm", "wood_hit_01.ogg", 0.13, 0, 0)],
    "button_3": [("wm", "wood_hit_03.ogg", 0.13, 0, 0)],
    "button_4": [("wm", "wood_hit_07.ogg", 0.11, 0, 0)],
    "switch_1": [("rpg", "metalClick.ogg", 0.20, 0, 0)],
    "switch_2": [("rpg", "metalLatch.ogg", 0.12, 0, 0)],
    "switch_3": [("wm", "wood_hit_04.ogg", 0.09, 0, 0), ("rpg", "metalClick.ogg", 0.12, -8, 0.04)],
    "refused_1": [("wm", "wood_close_01.ogg", 0.16, 0, 0), ("wm", "wood_close_01.ogg", 0.16, -3, 0.12)],
    "refused_2": [("wm", "wood_close_02.ogg", 0.16, 0, 0), ("wm", "wood_close_02.ogg", 0.16, -3, 0.13)],
    "unit_1": [("rpg", "handleSmallLeather.ogg", 0.24, 0, 0)],
    "unit_2": [("rpg", "handleSmallLeather2.ogg", 0.24, 0, 0)],
    "unit_3": [("rpg", "clothBelt2.ogg", 0.45, 0, 0)],
    "unit_4": [("rpg", "clothBelt.ogg", 0.45, 0, 0)],
    "order_1": [("ovani", "Equip.wav", 0.60, 0, 0)],
    "order_2": [("rpg", "clothBelt.ogg", 0.40, 0, 0), ("rpg", "metalLatch.ogg", 0.12, -4, 0.14)],
    "order_3": [("rpg", "drawKnife3.ogg", 0.30, 0, 0), ("rpg", "beltHandle1.ogg", 0.20, -3, 0.10)],
    "person_1": [("rpg", "cloth1.ogg", 0.45, 0, 0)],
    "person_2": [("rpg", "cloth2.ogg", 0.30, 0, 0)],
    "person_3": [("rpg", "cloth3.ogg", 0.40, 0, 0)],
    "card_1": [("paper", "Paper Sound - 1.wav", 0.30, 0, 0)],
    "card_2": [("paper", "Paper Sound - 2.wav", 0.30, 0, 0)],
    "card_3": [("paper", "Paper Sound - 3.wav", 0.32, 0, 0)],
    "open_1": [("map", "snd_use_map.wav", 0.60, 0, 0)],
    "open_2": [("paper", "Paper Sound - 1.wav", 0.48, 0, 0)],
    "open_3": [("paper", "Paper Sound - 3.wav", 0.55, 0, 0)],
    "close_1": [("paper", "Paper Sound - 2.wav", 0.24, 0, 0), ("rpg", "bookClose.ogg", 0.14, -10, 0.12)],
    "close_2": [("rpg", "bookClose.ogg", 0.14, -4, 0), ("paper", "Paper Sound - 3.wav", 0.18, 0, 0)],
    "letter_1": [("paper", "Paper Ripped - 1.wav", 0.16, -8, 0), ("paper", "Paper Sound - 4.wav", 0.80, 0, 0.14)],
    "letter_2": [("paper", "Paper Sound - 2.wav", 0.50, 0, 0), ("paper", "Paper Sound - 1.wav", 0.40, -4, 0.28)],
    "page_1": [("flips", "book_flip.8.ogg", 0.40, 0, 0)],
    "page_2": [("flips", "book_flip.4.ogg", 0.48, 0, 0)],
    "page_3": [("flips", "book_flip.6.ogg", 0.48, 0, 0)],
    "page_4": [("flips", "book_flip.7.ogg", 0.60, 0, 0)],
    "seal_1": [("rpg", "dropLeather.ogg", 0.25, -4, 0), ("wm", "wood_close_02.ogg", 0.22, 0, 0.02)],
    "seal_2": [("rpg", "dropLeather.ogg", 0.25, -4, 0), ("wm", "wood_hammer_01.ogg", 0.22, 0, 0.02)],
    "seal_3": [("rpg", "bookPlace1.ogg", 0.18, 0, 0), ("wm", "wood_close_01.ogg", 0.22, -3, 0.03)],
    "coin_1": [("rpg", "handleCoins.ogg", 0.60, 0, 0)],
    "coin_2": [("rpg", "handleCoins2.ogg", 0.30, 0, 0)],
    "coin_3": [("ovani", "Loot Gold.wav", 0.45, 0, 0)],
}


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE),
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return array.array("f", raw)


def gain(db):
    return 10 ** (db / 20)


def trimmed(samples, seconds, onset):
    """From just before the first sound, `seconds` long, faded in and out."""
    peak = max(max(samples), -min(samples))
    start = next(i for i, v in enumerate(samples) if abs(v) > peak * onset)
    start = max(0, start - FADE_IN)
    out = list(samples[start:start + int(seconds * RATE)])
    tail = max(1, len(out) // 4)
    for i in range(min(FADE_IN, len(out))):
        out[i] *= i / FADE_IN
    for i in range(tail):
        out[-1 - i] *= i / tail
    return out


def high_passed(samples, hz):
    """Two one-pole passes: what a small speaker cannot give is taken out, not turned up."""
    keep = 1 / (1 + 2 * math.pi * hz / RATE)
    for _ in range(2):
        out, last_in, last_out = [], 0.0, 0.0
        for v in samples:
            last_out = keep * (last_out + v - last_in)
            last_in = v
            out.append(last_out)
        samples = out
    return samples


def levelled(samples):
    squares = [v * v for v in samples]
    loud = max(math.sqrt(sum(squares[i:i + WINDOW]) / WINDOW)
               for i in range(0, max(1, len(samples) - WINDOW + 1), WINDOW // 5))
    peak = max(max(samples), -min(samples))
    by = min(gain(LOUD_DB) / loud, gain(PEAK_DB) / peak)
    return [v * by for v in samples]


def main():
    if len(sys.argv) != 8:
        sys.exit(__doc__)
    folders = dict(zip(("rpg", "paper", "map", "flips", "wm", "ovani"), sys.argv[1:7]))
    out_dir = sys.argv[7]
    for name, layers in CUTS.items():
        mix = []
        for source, file, seconds, db, delay in layers:
            # paper swells slowly: it is taken up nearer its loudest, or a press seems to lag
            onset = 0.3 if source == "paper" else 0.1
            part = trimmed(load(os.path.join(folders[source], file)), seconds, onset)
            # each layer is brought to the same peak before its own gain
            peak = max(max(part), -min(part))
            at = int(delay * RATE)
            mix.extend([0.0] * max(0, at + len(part) - len(mix)))
            for i, v in enumerate(part):
                mix[at + i] += v / peak * gain(db)
        if name.split("_")[0] in HIGH_PASS_HZ:
            mix = high_passed(mix, HIGH_PASS_HZ[name.split("_")[0]])
        data = array.array("h", (int(round(v * 32767)) for v in levelled(mix)))
        with wave.open(os.path.join(out_dir, name + ".wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(data.tobytes())


if __name__ == "__main__":
    main()
