#!/usr/bin/env python3
"""Cuts the units' one-shots and the gallop (assets/audio/units/) from Freesound previews.

    python3 tools/audio/unit_cuts.py SOURCE_DIR OUT_DIR

SOURCE_DIR holds the previews under their own names, <id>_<user>-hq.mp3
(assets/audio/units/SOURCES.md). Needs ffmpeg. Mono 44.1 kHz 16-bit.
"""
import array
import math
import os
import re
import subprocess
import sys
import wave

RATE = 44100
PEAK_DB = -3.0       # the one-shots' peak
LOOP_LUFS = -20.0    # the gallop and the settle, as the march loops
CEILING_DB = -1.0

# take -> (preview, seconds in the preview where the cut starts, seconds kept, seconds of
# fade-out, LUFS): a level of None is a plain peak of PEAK_DB (too short to measure)
HITS = {
    "impact_clash_1": ("471095_9856191", 0.993, 1.20, 0.30, -20.0),
    "impact_clash_2": ("370203_4682356", 0.004, 0.38, 0.12, None),
    "swing_whoosh": ("877976_19512113", 0.050, 0.24, 0.10, None),
    "volley_shot": ("384918_984733", 0.078, 0.50, 0.10, -21.0),
    "volley_arrow": ("534956_579267", 0.112, 0.40, 0.10, -22.0),
}

# The settle: (start in the preview, seconds kept, where it lands in the take, gain dB).
# Two light clinks, then the clank, whose peak stands at balance `map3d_unit_settle_hit_s`.
EQUIP = "707667_2407572"
EQUIP_PARTS = [(10.036, 0.09, 0.10, -9.0), (25.470, 0.09, 0.14, -8.0), (66.592, 0.54, 0.216, 0.0)]
EQUIP_S = 0.76

# The gallop: the recording repeats every GALLOP_LOOP samples; one repeat, its
# end faded into its start. The old film library's hiss and rumble are taken down.
GALLOP = "437104_2524442"
GALLOP_START_S = 3.0
GALLOP_LOOP = 562171
GALLOP_CROSS_S = 0.25
GALLOP_CLEAN = "highpass=f=70,afftdn=nr=18:nf=-32:tn=1"


def load(folder, name, filters=None):
    cmd = ["ffmpeg", "-v", "error", "-i", os.path.join(folder, name + "-hq.mp3")]
    if filters:
        cmd += ["-af", filters]
    cmd += ["-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"]
    return array.array("f", subprocess.run(cmd, capture_output=True, check=True).stdout)


def gain(db):
    return 10 ** (db / 20)


def peak(samples):
    return max(max(samples), -min(samples))


def cut(samples, start, seconds, fade):
    """`seconds` from `start`, 2 ms faded in and `fade` seconds faded out."""
    first = int(start * RATE)
    out = list(samples[first:first + int(seconds * RATE)])
    head = int(0.002 * RATE)
    tail = min(len(out), int(fade * RATE))
    for i in range(head):
        out[i] *= i / head
    for i in range(tail):
        out[-1 - i] *= i / tail
    return out


def lufs(samples):
    raw = array.array("f", samples).tobytes()
    log = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                          "-af", "ebur128", "-f", "null", "-"], input=raw, capture_output=True, check=True)
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log.stderr.decode())[-1])


def limited(samples, ceiling):
    """A peak limiter that looks 3 ms ahead and lets go over 60 ms."""
    ahead = int(0.003 * RATE)
    release = math.exp(-1 / (0.060 * RATE))
    need = [min(1.0, ceiling / abs(v)) if v else 1.0 for v in samples]
    held, now = [1.0] * len(samples), 1.0
    for i in range(len(samples)):
        want = min(need[i:i + ahead + 1])
        now = want if want < now else want + (now - want) * release
        held[i] = now
    return [max(-ceiling, min(ceiling, v * g)) for v, g in zip(samples, held)]


def loudness(samples, target=LOOP_LUFS):
    """Brought to `target` LUFS under the ceiling: what the limiter takes is made up again."""
    by = gain(target - lufs(samples))
    for _ in range(6):
        out = limited([v * by for v in samples], gain(CEILING_DB - 0.05))
        short = target - lufs(out)
        if abs(short) < 0.2:
            break
        by *= gain(short)
    return out


def save(out_dir, name, samples):
    data = array.array("h", (int(round(v * 32767)) for v in samples))
    with wave.open(os.path.join(out_dir, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    folder, out_dir = sys.argv[1:3]

    for name, (source, start, seconds, fade, level) in HITS.items():
        take = cut(load(folder, source), start, seconds, fade)
        by = gain(PEAK_DB) / peak(take)
        take = [v * by for v in take]
        save(out_dir, name, take if level is None else loudness(take, level))

    source = load(folder, EQUIP)
    mix = [0.0] * int(EQUIP_S * RATE)
    for start, seconds, at, db in EQUIP_PARTS:
        part = cut(source, start, seconds, seconds / 3)
        top = peak(part)
        for i, v in enumerate(part):
            mix[int(at * RATE) + i] += v / top * gain(db)
    save(out_dir, "garrison_equip", loudness(mix))

    source = load(folder, GALLOP, GALLOP_CLEAN)
    first, cross = int(GALLOP_START_S * RATE), int(GALLOP_CROSS_S * RATE)
    loop = list(source[first:first + GALLOP_LOOP])
    after = source[first + GALLOP_LOOP:first + GALLOP_LOOP + cross]
    for i in range(cross):
        t = i / cross * math.pi / 2
        loop[i] = loop[i] * math.sin(t) + after[i] * math.cos(t)
    save(out_dir, "march_gallop", loudness(loop))


if __name__ == "__main__":
    main()
