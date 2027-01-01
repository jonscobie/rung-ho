"""Original retro sound effects and music, synthesised with the standard library."""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
VOLUME = 0.35

Samples = list[float]


def tone(start: float, end: float, seconds: float, duty: float = 0.5) -> Samples:
    """A square wave sliding between two pitches, with a linear fade out."""
    count, phase, result = int(RATE * seconds), 0.0, []
    for index in range(count):
        progress = index / count
        phase += (start + (end - start) * progress) / RATE
        result.append((1.0 if phase % 1.0 < duty else -1.0) * (1.0 - progress))
    return result


def triangle(pitch: float, seconds: float) -> Samples:
    count = int(RATE * seconds)
    return [
        (4 * abs((index * pitch / RATE) % 1.0 - 0.5) - 1) * (1 - index / count) ** 0.5
        for index in range(count)
    ]


def noise(seconds: float, hold: int, seed: int) -> Samples:
    """Noise held for several samples at a time, which lowers its pitch."""
    source, value, result = random.Random(seed), 0.0, []
    count = int(RATE * seconds)
    for index in range(count):
        if index % hold == 0:
            value = source.uniform(-1, 1)
        result.append(value * (1 - index / count) ** 2)
    return result


def mix(*tracks: Samples) -> Samples:
    length = max(map(len, tracks))
    return [sum(t[i] for t in tracks if i < len(t)) / len(tracks) for i in range(length)]


def note(semitones: int) -> float:
    """Pitch relative to middle C."""
    return 261.63 * 2 ** (semitones / 12)


def melody(steps: list[int | None], seconds: float, duty: float = 0.25) -> Samples:
    result: Samples = []
    for step in steps:
        silent = [0.0] * int(RATE * seconds)
        result += silent if step is None else tone(note(step), note(step), seconds, duty)
    return result


def bass(steps: list[int], seconds: float) -> Samples:
    return [sample for step in steps for sample in triangle(note(step), seconds)]


def song(beat: float, line: list[int], lead: list[int | None], duty: float = 0.25) -> Samples:
    """A tune over a bass line that repeats for as long as the tune lasts."""
    repeats = len(lead) // len(line)
    return mix(bass(line * repeats, beat), [s * 0.5 for s in melody(lead, beat, duty)])


def level_music() -> Samples:
    line = [-24, -12, -17, -12, -24, -12, -17, -12, -19, -7, -12, -7, -17, -5, -10, -5]
    lead: list[int | None] = [
        0, None, 4, None, 7, None, 4, None, 5, None, 9, None, 7, 5, 2, None,
        0, None, 4, None, 7, None, 12, None, 9, None, 5, None, 7, None, None, None,
    ]  # fmt: skip
    return song(0.16, line, lead)


def second_level_music() -> Samples:
    """A sneaking tune in A minor."""
    line = [-27, -15, -20, -15, -27, -15, -20, -15, -22, -10, -15, -10, -20, -8, -13, -8]
    lead: list[int | None] = [
        9, None, None, 12, None, 11, 9, None, 4, None, None, None, 8, None, 9, None,
        5, None, None, 9, None, 7, 5, None, 4, None, 8, None, 11, None, None, None,
        9, None, None, 12, None, 14, 16, None, 12, None, None, None, 9, None, 12, None,
        14, None, 12, None, 9, None, 5, None, 8, None, 11, None, 8, None, 4, None,
    ]  # fmt: skip
    return song(0.15, line, lead, 0.5)


def third_level_music() -> Samples:
    """A bouncing tune in F."""
    line = [-19, -7, -19, -7, -14, -2, -14, -2, -17, -5, -17, -5, -12, 0, -12, 0]
    lead: list[int | None] = [
        5, 9, 12, None, 17, None, 12, None, 10, 14, 17, None, 14, None, 10, None,
        7, 10, 14, None, 19, None, 14, None, 12, 16, 12, None, 7, None, None, None,
        5, None, 5, 9, 12, None, 9, None, 10, None, 10, 14, 17, None, 14, None,
        16, None, 14, None, 12, None, 10, None, 9, None, 7, None, 5, None, None, None,
    ]  # fmt: skip
    return song(0.135, line, lead, 0.125)


def finale_music() -> Samples:
    """An urgent tune in C minor for the showdown."""
    line = [-24, -24, -12, -24, -24, -12, -24, -12, -28, -28, -16, -28, -26, -14, -25, -13]
    lead: list[int | None] = [
        12, None, 12, 15, None, 12, 19, None, 20, None, 19, 15, 17, None, 14, 11,
        12, None, 12, 15, None, 19, 24, None, 20, None, 24, 20, 23, 19, 17, 14,
    ]  # fmt: skip
    return song(0.11, line, lead)


def ending_music() -> Samples:
    """A gentle waltz for Ada's rescue."""
    line = [-24, -12, -12, -19, -7, -7, -17, -5, -5, -24, -12, -12]
    lead: list[int | None] = [
        7, None, 12, 16, None, 14, 12, None, 9, 7, None, None,
        9, None, 12, 14, None, 11, 12, None, None, 12, None, None,
    ]  # fmt: skip
    return song(0.24, line, lead, 0.5)


def hammer_music() -> Samples:
    return melody([12, 16, 19, 16, 12, 16, 19, 24, 14, 17, 21, 17, 14, 17, 21, 26], 0.09)


def build() -> dict[str, Samples]:
    return {
        "jump": tone(280, 720, 0.2),
        "score": melody([12, 19], 0.07),
        "pickup": melody([7, 12, 16, 19], 0.05),
        "smash": mix(noise(0.25, 6, 1), tone(220, 60, 0.25)),
        "crumble": noise(0.35, 18, 4),
        "throw": noise(0.12, 14, 2),
        "die": tone(700, 90, 0.8) + noise(0.3, 20, 3),
        "win": melody([0, 4, 7, 12, 7, 12, 16, 19], 0.11),
        "game_over": melody([7, 4, 0, -5, -12], 0.22),
        "extra_life": melody([12, 16, 19, 24, 19, 24], 0.07),
        "menu_move": tone(520, 520, 0.03),
        "menu_select": melody([7, 14], 0.05),
        "clang": mix(tone(1250, 1180, 0.25, 0.3), tone(1870, 1800, 0.18, 0.5)),
        "ignite": mix(noise(0.35, 9, 5), tone(160, 420, 0.35)),
        "switch_off": tone(520, 40, 1.1, 0.35),
        "music_level": level_music(),
        "music_level_2": second_level_music(),
        "music_level_3": third_level_music(),
        "music_finale": finale_music(),
        "music_ending": ending_music(),
        "music_hammer": hammer_music(),
    }


def save_all(directory: Path) -> list[str]:
    sounds = build()
    for name, samples in sounds.items():
        with wave.open(str(directory / f"{name}.wav"), "wb") as output:
            output.setnchannels(1)
            output.setsampwidth(2)
            output.setframerate(RATE)
            values = (int(max(-1.0, min(1.0, s)) * VOLUME * 32767) for s in samples)
            output.writeframes(b"".join(struct.pack("<h", value) for value in values))
    return list(sounds)
