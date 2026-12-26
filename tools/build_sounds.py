"""Synthesizes the short game sounds into assets/sounds/*.wav (32 kHz mono, which LOVE Potion plays reliably).

usage: python tools/build_sounds.py
"""
import array
import math
import pathlib
import random
import wave

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "sounds"
RATE = 32000


def tone(seconds, start, end=None, shape="sine", volume=0.4, decay=4.0):
    """One note gliding from start to end Hz and fading out."""
    end, phase, samples = end or start, 0.0, []
    for i in range(int(seconds * RATE)):
        t = i / (seconds * RATE)
        phase += (start + (end - start) * t) / RATE
        wave_value = math.sin(math.tau * phase) if shape == "sine" else 4 * abs(phase % 1 - 0.5) - 1
        samples.append(wave_value * volume * math.exp(-decay * t) * min(1, i / 60) * min(1, (1 - t) * 20))
    return samples


def noise(seconds, volume=0.4, decay=6.0, smooth=0.5):
    rng, value, samples = random.Random(1), 0.0, []
    for i in range(int(seconds * RATE)):
        value += (rng.uniform(-1, 1) - value) * smooth
        t = i / (seconds * RATE)
        samples.append(value * volume * math.exp(-decay * t) * min(1, (1 - t) * 20))
    return samples


def mix(*parts):
    """parts are (delay in seconds, samples)."""
    total = [0.0] * max(int(delay * RATE) + len(samples) for delay, samples in parts)
    for delay, samples in parts:
        for i, value in enumerate(samples):
            total[int(delay * RATE) + i] += value
    return total


SOUNDS = {
    "correct": mix((0, tone(0.12, 784, shape="tri")), (0.09, tone(0.3, 1175, shape="tri"))),
    "wrong": tone(0.3, 240, 130, "tri", 0.45),
    "shove": mix((0, noise(0.16, 0.7, 7, 0.25)), (0, tone(0.16, 190, 80, "sine", 0.6))),
    "whiff": noise(0.14, 0.3, 5, 0.7),
    "crash": mix((0, noise(0.3, 0.8, 8, 0.15)), (0, tone(0.25, 130, 60, "tri", 0.5))),
    "jump": tone(0.18, 330, 700, "sine", 0.3),
    "move": tone(0.06, 520, 620, "sine", 0.25),
    "roll": noise(0.22, 0.45, 4, 0.12),
    "horn": mix((0, tone(0.55, 311, shape="tri", volume=0.3, decay=1.2)), (0, tone(0.55, 370, shape="tri", volume=0.3, decay=1.2))),
    "ready": tone(0.12, 660, 660, "tri", 0.35),
    "count": tone(0.15, 520, 520, "tri", 0.4),
    "go": tone(0.4, 1040, 1040, "tri", 0.4),
    "finish": mix(*[(i * 0.12, tone(0.35, hz, shape="tri", volume=0.35)) for i, hz in enumerate((523, 659, 784, 1047))]),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, samples in SOUNDS.items():
        with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
            file.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
            file.writeframes(array.array("h", (int(max(-1, min(1, value)) * 32000) for value in samples)).tobytes())
    print(f"{len(SOUNDS)} sounds")


if __name__ == "__main__":
    main()
