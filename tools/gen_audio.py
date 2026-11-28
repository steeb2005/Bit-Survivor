"""Generates all game audio as 16-bit mono WAVs (stdlib only).

Outputs:
  audio/sfx/*.wav   - one-shot sound effects
  audio/music/*.wav - seamless chiptune loops (main + boss)

Run:  py -3.13 tools/gen_audio.py
"""
import math
import os
import random
import struct
import wave

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..")
SFX_DIR = os.path.join(ROOT, "audio", "sfx")
MUSIC_DIR = os.path.join(ROOT, "audio", "music")
random.seed(1337)


# ---------------------------------------------------------------------------
# DSP helpers
# ---------------------------------------------------------------------------
def _waveform(ph: float, kind: str, duty: float) -> float:
    p = ph % 1.0
    if kind == "square":
        return 1.0 if p < duty else -1.0
    if kind == "tri":
        return 4.0 * abs(p - 0.5) - 1.0
    if kind == "saw":
        return 2.0 * p - 1.0
    return math.sin(2.0 * math.pi * p)


def synth_note(buf, start: float, dur: float, f0: float, f1, kind: str = "square",
               duty: float = 0.5, tau: float = 0.1, attack: float = 0.004,
               gain: float = 0.2, wrap: bool = False) -> None:
    """Add an enveloped oscillator into buf at time offset start (seconds)."""
    n = int(dur * SR)
    begin = int(start * SR)
    total = len(buf)
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = f0 if f1 is None else f0 + (f1 - f0) * (t / max(dur, 1e-6))
        phase += f / SR
        e = min(1.0, t / max(attack, 1e-5)) * math.exp(-t / max(tau, 1e-5))
        s = _waveform(phase, kind, duty) * e * gain
        j = begin + i
        if wrap:
            j %= total
        if 0 <= j < total:
            buf[j] += s


def synth_noise(buf, start: float, dur: float, tau: float = 0.05,
                gain: float = 0.2, lp: float = 0.5, attack: float = 0.002,
                wrap: bool = False) -> None:
    n = int(dur * SR)
    begin = int(start * SR)
    total = len(buf)
    prev = 0.0
    for i in range(n):
        t = i / SR
        s = random.uniform(-1.0, 1.0)
        prev += lp * (s - prev)
        e = min(1.0, t / max(attack, 1e-5)) * math.exp(-t / max(tau, 1e-5))
        j = begin + i
        if wrap:
            j %= total
        if 0 <= j < total:
            buf[j] += prev * e * gain


def finalize(sig, peak: float = 0.8):
    top = max(1e-9, max(abs(s) for s in sig))
    k = peak / top
    return [max(-1.0, min(1.0, s * k)) for s in sig]


def write_wav(path: str, sig) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    frames = b"".join(struct.pack("<h", int(s * 32767.0)) for s in sig)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(frames)
    print("  wrote %s (%.1fs)" % (os.path.relpath(path, ROOT), len(sig) / SR))


def sfx(dur: float) -> list:
    return [0.0] * int(dur * SR)


def midi(m: float) -> float:
    return 440.0 * math.pow(2.0, (m - 69.0) / 12.0)


# ---------------------------------------------------------------------------
# SFX
# ---------------------------------------------------------------------------
def gen_sfx() -> None:
    print("SFX:")
    out = {}

    b = sfx(0.06); synth_note(b, 0, 0.05, 900, 650, "square", 0.5, 0.015, 0.002, 0.3); out["click"] = b

    b = sfx(0.09); synth_noise(b, 0, 0.08, 0.03, 0.22, 0.4); synth_note(b, 0, 0.07, 1100, 480, "square", 0.5, 0.035, 0.002, 0.18); out["shoot"] = b

    b = sfx(0.26); synth_noise(b, 0, 0.25, 0.12, 0.28, 0.12); synth_note(b, 0, 0.22, 220, 80, "saw", 0.5, 0.1, 0.004, 0.22); out["shoot_fire"] = b

    b = sfx(0.16); synth_note(b, 0, 0.14, 330, 130, "tri", 0.5, 0.06, 0.003, 0.34); synth_noise(b, 0, 0.06, 0.03, 0.14, 0.5); out["axe"] = b

    b = sfx(0.13); synth_noise(b, 0, 0.12, 0.045, 0.42, 0.85); out["whip"] = b

    b = sfx(0.32); synth_note(b, 0, 0.3, 520, 940, "sine", 0.5, 0.13, 0.004, 0.2); synth_note(b, 0.02, 0.28, 780, 1400, "sine", 0.5, 0.12, 0.004, 0.12); out["holy"] = b

    b = sfx(0.13); synth_note(b, 0, 0.12, 620, 1250, "square", 0.3, 0.05, 0.002, 0.2); out["bolt"] = b

    b = sfx(0.22); synth_noise(b, 0, 0.2, 0.06, 0.5, 0.9); synth_note(b, 0, 0.18, 1500, 180, "saw", 0.5, 0.08, 0.002, 0.22); out["lightning"] = b

    b = sfx(0.07); synth_note(b, 0, 0.06, 210, 120, "square", 0.5, 0.025, 0.001, 0.28); synth_noise(b, 0, 0.045, 0.02, 0.18, 0.5); out["hit"] = b

    b = sfx(0.22); synth_noise(b, 0, 0.2, 0.08, 0.26, 0.3); synth_note(b, 0, 0.18, 300, 70, "square", 0.4, 0.09, 0.002, 0.22); out["die"] = b

    b = sfx(0.28); synth_note(b, 0, 0.25, 250, 100, "saw", 0.5, 0.1, 0.003, 0.32); synth_noise(b, 0, 0.12, 0.05, 0.18, 0.3); out["hurt"] = b

    b = sfx(0.1); synth_note(b, 0, 0.09, 900, 1500, "square", 0.25, 0.05, 0.002, 0.16); out["xp"] = b

    b = sfx(0.16); synth_note(b, 0, 0.07, 1250, None, "square", 0.3, 0.04, 0.002, 0.2); synth_note(b, 0.06, 0.09, 1670, None, "square", 0.3, 0.05, 0.002, 0.2); out["coin"] = b

    b = sfx(0.3); synth_note(b, 0, 0.28, midi(64), None, "sine", 0.5, 0.14, 0.004, 0.13); synth_note(b, 0.02, 0.26, midi(68), None, "sine", 0.5, 0.13, 0.004, 0.11); synth_note(b, 0.04, 0.24, midi(71), None, "sine", 0.5, 0.12, 0.004, 0.1); out["heart"] = b

    b = sfx(0.38); synth_note(b, 0, 0.36, 300, 1500, "saw", 0.5, 0.18, 0.01, 0.2); out["magnet"] = b

    b = sfx(0.65); synth_noise(b, 0, 0.6, 0.3, 0.55, 0.08); synth_note(b, 0, 0.5, 90, 38, "sine", 0.5, 0.3, 0.003, 0.5); out["bomb"] = b

    b = sfx(0.3); synth_note(b, 0, 0.05, 820, None, "square", 0.4, 0.02, 0.002, 0.2); synth_note(b, 0.16, 0.05, 600, None, "square", 0.4, 0.02, 0.002, 0.2); out["clock"] = b

    b = sfx(0.6); notes = [523, 659, 784, 1047]; [synth_note(b, i * 0.07, 0.14, f, None, "square", 0.3, 0.1, 0.003, 0.17) for i, f in enumerate(notes)]; synth_noise(b, 0.28, 0.25, 0.12, 0.06, 0.85); out["chest"] = b

    b = sfx(0.55); notes = [523, 659, 784, 1047]; [synth_note(b, i * 0.09, 0.2, f, None, "square", 0.35, 0.16, 0.003, 0.19) for i, f in enumerate(notes)]; out["levelup"] = b

    b = sfx(0.85); synth_note(b, 0, 0.8, 95, 42, "saw", 0.5, 0.5, 0.01, 0.48); synth_note(b, 0, 0.8, 55, 30, "square", 0.3, 0.5, 0.01, 0.24); synth_noise(b, 0, 0.7, 0.4, 0.26, 0.1); out["boss_roar"] = b

    b = sfx(0.55); synth_note(b, 0, 0.5, 1500, 320, "sine", 0.5, 0.3, 0.005, 0.2); synth_noise(b, 0, 0.4, 0.25, 0.07, 0.8); out["freeze"] = b

    b = sfx(1.1); notes = [523, 659, 784, 1047, 1319]; [synth_note(b, i * 0.13, 0.4, f, None, "square", 0.4, 0.3, 0.004, 0.18) for i, f in enumerate(notes)]; synth_note(b, 0, 1.0, midi(48), None, "tri", 0.5, 0.8, 0.01, 0.2); out["win"] = b

    b = sfx(1.0); notes = [392, 349, 311, 262]; [synth_note(b, i * 0.2, 0.45, f, f * 0.94, "tri", 0.5, 0.32, 0.006, 0.22) for i, f in enumerate(notes)]; out["lose"] = b

    for name, sig in out.items():
        write_wav(os.path.join(SFX_DIR, name + ".wav"), finalize(sig, 0.85))


# ---------------------------------------------------------------------------
# Music
# ---------------------------------------------------------------------------
def gen_music() -> None:
    print("Music:")

    def track(bars, chords, roots, bpm, lead_pattern, lead_gain, hat_16ths, duty, swing):
        spb = 60.0 / bpm
        bar_dur = 4.0 * spb
        total = bar_dur * bars
        n = int(total * SR)
        buf = [0.0] * n
        for bi in range(bars):
            t0 = bi * bar_dur
            chord = chords[bi]
            # Pad: soft sustained square chord.
            for m in chord:
                synth_note(buf, t0, bar_dur * 0.97, midi(m), None, "square", 0.5,
                           bar_dur * 0.85, 0.06, 0.042, wrap=True)
            # Bass: driving eighth notes.
            for b8 in range(8):
                synth_note(buf, t0 + b8 * spb * 0.5, spb * 0.44, midi(roots[bi]), None,
                           "tri", 0.5, spb * 0.28, 0.004, 0.15, wrap=True)
            # Lead: 16th arpeggio.
            tones = [chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[0] + 24]
            for s in range(16):
                idx = lead_pattern[s]
                if idx < 0:
                    continue
                off = (s * spb * 0.25) + (swing * spb * 0.25 if s % 2 == 1 else 0.0)
                synth_note(buf, t0 + off, spb * 0.24, midi(tones[idx]), None,
                           "square", duty, spb * 0.16, 0.003, lead_gain, wrap=True)
            # Drums.
            for s in range(16 if hat_16ths else 8):
                synth_noise(buf, t0 + s * spb * (0.25 if hat_16ths else 0.5), 0.05,
                            0.018, 0.028, 0.9, wrap=True)
            for beat in (1, 3):
                synth_noise(buf, t0 + beat * spb, 0.1, 0.06, 0.05, 0.45, wrap=True)
        return finalize(buf, 0.72)

    # Main theme: moody A-minor chiptune, 8 bars.
    am, fm, gm, em, emaj = [57, 60, 64], [53, 57, 60], [55, 59, 62], [52, 55, 59], [52, 56, 59]
    pat = [0, 1, 2, 3, 2, 1, -1, 1, 2, 3, -1, 2, 3, 2, 1, 0]
    main = track(
        bars=8,
        chords=[am, am, fm, gm, am, em, fm, emaj],
        roots=[45, 45, 41, 43, 45, 40, 41, 40],
        bpm=112,
        lead_pattern=pat,
        lead_gain=0.08,
        hat_16ths=False,
        duty=0.3,
        swing=0.12,
    )
    write_wav(os.path.join(MUSIC_DIR, "main.wav"), main)

    # Boss theme: faster, darker, relentless 16ths.
    dm, bb, cm, gm2, amaj = [50, 53, 57], [46, 50, 53], [48, 52, 55], [43, 46, 50], [45, 49, 52]
    pat2 = [0, 1, 2, 3, 0, 2, 1, 3, 2, 3, 0, 1, 3, 2, 1, 0]
    boss = track(
        bars=8,
        chords=[dm, dm, bb, cm, dm, dm, gm2, amaj],
        roots=[38, 38, 34, 36, 38, 38, 31, 33],
        bpm=140,
        lead_pattern=pat2,
        lead_gain=0.09,
        hat_16ths=True,
        duty=0.22,
        swing=0.0,
    )
    write_wav(os.path.join(MUSIC_DIR, "boss.wav"), boss)


if __name__ == "__main__":
    gen_sfx()
    gen_music()
    print("Done.")
