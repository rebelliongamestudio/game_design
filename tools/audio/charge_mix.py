"""Mix the sounds of a charge: its horn, many horses at the gallop, the first blow, a man ridden down, the riders' roar.

    python3 tools/audio/charge_mix.py GALLOP_WAV SOUNDZA_DIR ROAR_WAV HORN_WAV SHIELD_WAV OUT_DIR

The gallop is one horse's seamless loop laid over itself at `HORSES` turns of its own circle, so it still loops. A
rumble below `RUMBLE_HZ`, which no small speaker gives back, is taken out of everything, and the hoofs' strike above
`STRIKE_HZ` is lifted. A man ridden down (`TRAMPLES`) is a deep blow with a body's fall and armour
after it; every layer's own attack stands `at` seconds in.
The first blow (`SHOCK`) is made the same way, longer, with a shield struck in it. The horn's call is one long low note: a blast of a
real horn played slower, so deeper; `BRASS`
and `OVER_DB` bring out its overtones, which a small speaker needs. Mono 44.1 kHz 16-bit. Deterministic.
"""
import argparse
import os
import wave

import numpy as np
from scipy.signal import butter, sosfilt

from hit_mix import fitted, from_attack
from march_loop import SR, read

HORSES = [(0.0, 0.0), (0.137, -2.0), (0.291, -3.0), (0.434, -2.5), (0.618, -4.0), (0.773, -3.0), (0.905, -4.5)]  # turn, dB
RUMBLE_HZ, STRIKE_HZ, STRIKE_DB = 60, 350, 14.0
LOOP_PEAK_DB, DRIVE = -1.5, 1.8  # a soft knee: the crashes are dense, never clipped
SECONDS, FADE, PEAK_DB = 0.9, 0.35, -4.0
H, M = "hits_impacts/", "swords_melee/"
# cut -> [(layer, at s, speed, dB)]
TRAMPLES = {
    1: [(H + "deep_punch_impact", 0.0, 0.85, 0.0), (H + "body_fall_impact", 0.09, 1.0, -3.0), (M + "metal_armor_clank", 0.05, 0.9, 1.0)],
    2: [(H + "slam_1", 0.0, 0.85, 0.0), (H + "thud_fall", 0.12, 1.0, -3.0), (M + "short_metallic_impact_hit", 0.02, 0.85, -6.0)],
    3: [(H + "deep_punch_thud", 0.0, 0.9, 0.0), (H + "body_fall_impact", 0.14, 0.9, -2.0), ("doors_switches/break_crack_door", 0.0, 1.2, 2.0)],
    4: [(H + "dull_thud_impact", 0.0, 0.85, 0.0), (H + "thud_fall", 0.08, 0.9, -3.0), (M + "metal_armor_clank", 0.1, 1.05, -1.0)],
}
SHOCK = [(H + "slam_1", 0.0, 0.7, 0.0), (H + "deep_punch_impact", 0.0, 0.7, 0.0), ("doors_switches/break_crack_door", 0.02, 1.0, 1.0), (H + "body_fall_impact", 0.2, 0.85, -3.0)]
SHIELD_DB, SHOCK_S, SHOCK_FADE = -4.0, 1.3, 0.6
CALL_PITCH, CALL_S, CALL_FADE_S = 0.68, 3.4, 1.3  # times its own pitch: a deep horn, one breath long
BLAST_AT_S, SWELL_S = 0.6, 0.35  # past the blower's first wavering, into the held note
BRASS, OVER_HZ, OVER_DB, CALL_PEAK_DB = 1.8, 240, 11.0, -5.0
FIELD = [(0.17, -12.0), (0.36, -17.0), (0.55, -22.0)]  # what the open field gives back: (s later, dB)
ROAR_S, ROAR_FADE_S, ROAR_PEAK_DB = 2.6, 1.2, -6.0


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("gallop")
    ap.add_argument("pack")
    ap.add_argument("roar")
    ap.add_argument("horn")
    ap.add_argument("shield")
    ap.add_argument("out")
    a = ap.parse_args()
    one = read(a.gallop)
    herd = sum(np.roll(one, int(turn * len(one))) * 10 ** (db / 20) for turn, db in HORSES)
    twice = np.tile(herd, 2)  # filtered over two rounds, the second kept: no onset at the seam
    strike = sosfilt(butter(1, STRIKE_HZ, "highpass", fs=SR, output="sos"), twice)
    loop = __clear(twice + strike * 10 ** (STRIKE_DB / 20))[len(herd) :]
    __save(a.out, "charge_gallop", np.tanh(loop / np.abs(loop).max() * DRIVE), LOOP_PEAK_DB)
    for number, layers in TRAMPLES.items():
        __save(a.out, f"charge_trample_{number}", __blow(a.pack, layers, SECONDS, FADE), PEAK_DB)
    __save(a.out, "charge_shock", __blow(a.pack, SHOCK, SHOCK_S, SHOCK_FADE, read(a.shield)), PEAK_DB)
    __save(a.out, "charge_horn", __call(read(a.horn)), CALL_PEAK_DB)
    roar = read(a.roar)[: int(ROAR_S * SR)]
    k = int(ROAR_FADE_S * SR)
    roar[-k:] *= np.linspace(1.0, 0.0, k) ** 2
    roar[: SR // 20] *= np.linspace(0.0, 1.0, SR // 20)
    __save(a.out, "charge_roar", roar, ROAR_PEAK_DB)


def __blow(pack: str, layers: list, seconds: float, fade_s: float, shield: np.ndarray | None = None) -> np.ndarray:
    n, fade = int(seconds * SR), int(fade_s * SR)
    mix = np.zeros(n)
    for name, at, speed, db in layers:
        x = from_attack(read(os.path.join(pack, name + ".wav")))
        x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)
        begins = int(at * SR)
        mix[begins:] += fitted(x, n - begins) * 10 ** (db / 20)
    if shield is not None:
        mix += fitted(from_attack(shield), n) * 10 ** (SHIELD_DB / 20)
    mix = __clear(mix)
    mix = np.tanh(mix / np.abs(mix).max() * DRIVE)
    mix[-fade:] *= np.linspace(1.0, 0.0, fade) ** 2
    return mix


def __call(blast: np.ndarray) -> np.ndarray:
    n, fall = int(CALL_S * SR), int(CALL_FADE_S * SR)
    blast = blast[int(BLAST_AT_S * SR) :] / np.abs(blast).max()
    x = np.interp(np.arange(n) * CALL_PITCH, np.arange(len(blast)), blast, right=0.0)
    x = np.tanh((x + 0.25 * x * x) * BRASS)  # both even and odd overtones, or a small speaker loses it
    x += sosfilt(butter(2, OVER_HZ, "highpass", fs=SR, output="sos"), x) * 10 ** (OVER_DB / 20)
    rise = int(SWELL_S * SR)
    x[:rise] *= np.sin(np.linspace(0.0, np.pi / 2, rise))
    x[-fall:] *= np.linspace(1.0, 0.0, fall) ** 1.5
    out = np.concatenate([x, np.zeros(int(0.7 * SR))])
    far = sosfilt(butter(1, 1200, "lowpass", fs=SR, output="sos"), out)
    for later, db in FIELD:
        out[int(later * SR) :] += far[: -int(later * SR)] * 10 ** (db / 20)
    return __clear(out)


def __clear(x: np.ndarray) -> np.ndarray:
    return sosfilt(butter(3, RUMBLE_HZ, "highpass", fs=SR, output="sos"), x)


def __save(out: str, name: str, x: np.ndarray, peak_db: float) -> None:
    x = x * 10 ** (peak_db / 20) / np.abs(x).max()
    with wave.open(os.path.join(out, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main()
