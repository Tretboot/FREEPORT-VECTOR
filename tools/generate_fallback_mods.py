#!/usr/bin/env python3
"""Generate two clean-room original ProTracker 4-channel (.mod) fallback tracks.

Outputs (each < 24 KB) into `godot_project/assets/audio/mod/`:
  - `freeport_sector_original.mod` : atmospheric sci-fi synth bass + arpeggio + pulse lead + hihat
  - `freeport_alert_original.mod`  : tense rhythmic chase/alert synth + kick/snare + urgent arpeggio
"""
from __future__ import annotations

import math
import pathlib
import struct

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "godot_project" / "assets" / "audio" / "mod"

# Standard ProTracker period table (C-1..B-3)
NOTE_PERIODS = {
    "C-1": 856, "C#1": 808, "D-1": 762, "D#1": 720, "E-1": 678, "F-1": 640,
    "F#1": 604, "G-1": 570, "G#1": 538, "A-1": 508, "A#1": 480, "B-1": 453,
    "C-2": 428, "C#2": 404, "D-2": 381, "D#2": 360, "E-2": 339, "F-2": 320,
    "F#2": 302, "G-2": 285, "G#2": 269, "A-2": 254, "A#2": 240, "B-2": 226,
    "C-3": 214, "C#3": 202, "D-3": 190, "D#3": 180, "E-3": 170, "F-3": 160,
    "F#3": 151, "G-3": 143, "G#3": 135, "A-3": 127, "A#3": 120, "B-3": 113,
}


def _s8(val: float) -> int:
    q = max(-128, min(127, int(round(val * 120.0))))
    return q & 0xFF


def _make_wave_sample(kind: str, length: int) -> bytes:
    buf = bytearray(length)
    seed = (len(kind) * 7919 + length) & 0x7FFFFFFF
    for i in range(length):
        u = i / float(length)
        seed = (seed * 1664525 + 1013904223) & 0x7FFFFFFF
        noise = ((seed & 0xFFFF) / 32768.0) - 1.0
        if kind == "saw":
            # 2 cycles of warm band-limited sawtooth (loopable)
            phase = (u * 2.0) % 1.0
            v = (2.0 * phase - 1.0) * 0.75 + 0.25 * math.sin(2.0 * math.pi * phase)
        elif kind == "pulse":
            # 2 cycles of 30% duty pulse (loopable)
            phase = (u * 2.0) % 1.0
            v = 0.72 if phase < 0.30 else -0.72
        elif kind == "sine_bass":
            # 2 cycles of punchy sub-bass (loopable)
            phase = (u * 2.0) % 1.0
            v = 0.75 * math.sin(2.0 * math.pi * phase) + 0.25 * math.sin(4.0 * math.pi * phase)
        elif kind == "kick":
            env = (1.0 - u) ** 2.2
            freq = 12.0 - 9.0 * min(1.0, u * 1.8)
            v = math.sin(2.0 * math.pi * freq * u * 3.0) * env
        elif kind == "snare":
            env = (1.0 - u) ** 1.9
            v = (noise * 0.75 + math.sin(2.0 * math.pi * 18.0 * u) * 0.35) * env
        elif kind == "hihat":
            env = (1.0 - u) ** 2.6
            v = noise * env * 0.7
        else:
            v = 0.0
        buf[i] = _s8(v)
    return bytes(buf)


def _encode_cell(sample: int = 0, note: str | None = None, eff: int = 0, param: int = 0) -> bytes:
    per = NOTE_PERIODS[note] if note else 0
    b0 = (sample & 0xF0) | ((per >> 8) & 0x0F)
    b1 = per & 0xFF
    b2 = ((sample & 0x0F) << 4) | (eff & 0x0F)
    b3 = param & 0xFF
    return bytes((b0, b1, b2, b3))


def _build_mod(
    title: str,
    samples: list[tuple[str, bytes, int, int, int]],
    patterns: list[list[list[tuple[int, str | None, int, int]]]],
    orders: list[int],
) -> bytes:
    out = bytearray()
    # 20-byte title
    t_bytes = title.encode("ascii", "ignore")[:20].ljust(20, b"\x00")
    out.extend(t_bytes)

    # 31 sample headers (30 bytes each)
    for idx in range(31):
        if idx < len(samples):
            name, pcm, vol, rep_off, rep_len = samples[idx]
            if len(pcm) % 2 == 1:
                pcm = pcm + b"\x00"
            n_bytes = name.encode("ascii", "ignore")[:22].ljust(22, b"\x00")
            out.extend(n_bytes)
            out.extend(struct.pack(">HBBHH", len(pcm) // 2, 0, min(64, vol), rep_off // 2, rep_len // 2))
        else:
            out.extend(b"\x00" * 30)

    # Song length, restart pos, 128-byte order table, M.K. signature
    out.append(len(orders))
    out.append(0)
    order_table = bytearray(128)
    for i, o in enumerate(orders[:128]):
        order_table[i] = o
    out.extend(order_table)
    out.extend(b"M.K.")

    # Patterns (64 rows x 4 channels x 4 bytes)
    for pat in patterns:
        assert len(pat) == 64
        for row in pat:
            assert len(row) == 4
            for smp, note, eff, prm in row:
                out.extend(_encode_cell(smp, note, eff, prm))

    # Sample PCM data
    for _, pcm, _, _, _ in samples:
        if len(pcm) % 2 == 1:
            pcm = pcm + b"\x00"
        out.extend(pcm)

    return bytes(out)


def build_sector_mod() -> bytes:
    samples = [
        ("synth_bass", _make_wave_sample("sine_bass", 256), 54, 0, 256),
        ("arp_saw", _make_wave_sample("saw", 256), 44, 0, 256),
        ("pulse_lead", _make_wave_sample("pulse", 256), 48, 0, 256),
        ("soft_hat", _make_wave_sample("hihat", 1024), 34, 0, 2),
    ]
    bass_line = ["A-1", "A-1", "F-1", "G-1"]
    arp_notes = ["A-2", "C-3", "E-3", "G-3"]
    lead_notes = ["E-3", None, "G-3", None, "A-3", None, "G-3", "E-3"]

    pat0 = []
    for r in range(64):
        bar = r // 16
        c0 = (1, bass_line[bar], 0xF, 6) if r == 0 else ((1, bass_line[bar], 0, 0) if r % 8 == 0 else (0, None, 0, 0))
        c1 = (2, arp_notes[r % 4], 0x0, 0x37) if r % 4 == 0 else (0, None, 0, 0)
        ln = lead_notes[(r // 4) % len(lead_notes)] if r % 4 == 0 else None
        c2 = (3, ln, 0x4, 0x42) if ln else (0, None, 0, 0)
        c3 = (4, "C-3", 0, 0) if r % 4 == 2 else (0, None, 0, 0)
        pat0.append([c0, c1, c2, c3])

    return _build_mod("FREEPORT SECTOR", samples, [pat0], [0])


def build_alert_mod() -> bytes:
    samples = [
        ("alert_kick", _make_wave_sample("kick", 1536), 64, 0, 2),
        ("alert_snare", _make_wave_sample("snare", 1536), 56, 0, 2),
        ("chase_bass", _make_wave_sample("saw", 256), 54, 0, 256),
        ("siren_pulse", _make_wave_sample("pulse", 256), 48, 0, 256),
    ]
    bass_seq = ["D-1", "D-1", "F-1", "G-1", "D-1", "D-1", "A#1", "A-1"]
    siren_seq = ["D-3", "A-2", "F-3", "D-3"]

    pat0 = []
    for r in range(64):
        c0 = (1, "C-2", 0xF, 4) if r == 0 else ((1, "C-2", 0, 0) if r % 4 == 0 else (0, None, 0, 0))
        c1 = (2, "D-2", 0, 0) if r % 8 == 4 else (0, None, 0, 0)
        c2 = (3, bass_seq[(r // 4) % len(bass_seq)], 0, 0) if r % 2 == 0 else (0, None, 0, 0)
        c3 = (4, siren_seq[(r // 2) % len(siren_seq)], 0x0, 0x37) if r % 4 == 0 else (0, None, 0, 0)
        pat0.append([c0, c1, c2, c3])

    return _build_mod("FREEPORT ALERT", samples, [pat0], [0])


def generate_all(out_dir: pathlib.Path = OUT_DIR) -> list[pathlib.Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    targets = [
        (out_dir / "freeport_sector_original.mod", build_sector_mod()),
        (out_dir / "freeport_alert_original.mod", build_alert_mod()),
    ]
    written: list[pathlib.Path] = []
    for path, data in targets:
        path.write_bytes(data)
        written.append(path)
    return written


if __name__ == "__main__":
    for p in generate_all():
        print(f"Wrote {p} ({p.stat().st_size} bytes)")
