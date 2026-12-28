#!/usr/bin/env python3
"""Generate the bundled FREEPORT FM original ProTracker soundtrack (clean-room).

Outputs (each < 24 KB) into `godot_project/assets/audio/mod/`:
  SECTOR : freeport_sector_original.mod, freeport_sector_drift.mod,
           freeport_lane_wander.mod, freeport_nebula_hum.mod
  POLICE : freeport_patrol.mod, freeport_customs_sweep.mod
  TENSE  : freeport_alert_original.mod, freeport_red_alert_one.mod,
           freeport_kobal_hunt.mod
  DOCKED : freeport_dock_lounge.mod, freeport_fm_nights.mod

All tracks are 100% original 4-channel `M.K.` modules composed procedurally
below — no third-party samples or patterns. The in-game AudioManager discovers
ONLY these bundled tracks by default (external .mod collections are opt-in via
the hidden `--audio-external-mods` CLI flag), and the AUTO director classifies
each track by filename/title keywords into its mood bucket.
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
        elif kind == "pad":
            # Detuned soft sine pair (loopable ambient pad)
            phase = u * 2.0
            v = 0.34 * math.sin(2.0 * math.pi * phase) + 0.30 * math.sin(2.0 * math.pi * phase * 1.007 + 0.4)
        elif kind == "bell":
            # Struck bell with inharmonic partial + exponential decay (non-loop)
            env = math.exp(-3.2 * u)
            v = (math.sin(2.0 * math.pi * 6.0 * u) * env
                 + 0.4 * math.sin(2.0 * math.pi * 16.5 * u) * math.exp(-5.5 * u)) * 0.9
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
        _sine_bass(54),
        _saw(44),
        _pulse(48),
        _hat(34),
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
        _kick(),
        _snare(),
        _saw(54, "chase_bass"),
        _pulse(48, "siren_pulse"),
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


# ---------------------------------------------------------------------------
# Generic mini-sequencer for the FREEPORT FM original soundtrack
# ---------------------------------------------------------------------------

def _ch(sample_idx: int, notes: list, every: int, eff: int = 0, prm: int = 0, off: int = 0) -> tuple:
    """Channel spec: trigger every `every` rows (with row offset `off`), cycling `notes`."""
    return (sample_idx, notes, every, eff, prm, off)


def build_pattern(channels: list) -> list:
    pat = []
    for r in range(64):
        row = []
        for smp, notes, every, eff, prm, off in channels:
            fired = bool(notes) and every > 0 and ((r + off) % every == 0)
            if fired:
                row.append((smp, notes[((r + off) // every) % len(notes)], eff, prm))
            else:
                row.append((0, None, 0, 0))
        pat.append(row)
    return pat


def _sine_bass(vol: int = 54, name: str = "synth_bass") -> tuple:
    return (name, _make_wave_sample("sine_bass", 256), vol, 0, 256)


def _saw(vol: int = 44, name: str = "arp_saw") -> tuple:
    return (name, _make_wave_sample("saw", 256), vol, 0, 256)


def _pulse(vol: int = 48, name: str = "pulse_lead") -> tuple:
    return (name, _make_wave_sample("pulse", 256), vol, 0, 256)


def _kick() -> tuple:
    return ("kick", _make_wave_sample("kick", 1536), 64, 0, 2)


def _snare() -> tuple:
    return ("snare", _make_wave_sample("snare", 1536), 56, 0, 2)


def _hat(vol: int = 34) -> tuple:
    return ("soft_hat", _make_wave_sample("hihat", 1024), vol, 0, 2)


def _pad() -> tuple:
    return ("soft_pad", _make_wave_sample("pad", 512), 38, 0, 512)


def _bell(vol: int = 40) -> tuple:
    return ("fm_bell", _make_wave_sample("bell", 512), vol, 0, 0)


def build_track(title: str, samples: list, patterns: list, orders: list) -> bytes:
    pats = [build_pattern(chs) for chs in patterns]
    return _build_mod(title, samples, pats, orders)


# --- SECTOR mood: wide-open space cruise -----------------------------------

def build_sector_drift_mod() -> bytes:
    samples = [_sine_bass(52), _saw(40), _pulse(44), _hat(28)]
    pat_a = [
        _ch(1, ["A-1", "F-1", "G-1", "E-1"], 16),
        _ch(2, ["A-2", "C-3", "E-3", "G-3"], 8),
        _ch(3, ["E-3", "G-3", "A-3", "G-3"], 8),
        _ch(4, ["C-3"], 4),
    ]
    pat_b = [
        _ch(1, ["F-1", "D-1", "G-1", "E-1"], 16),
        _ch(2, ["A-2", "E-3", "G-3", "B-3"], 8),
        _ch(3, ["C-3", "D-3", "E-3", "G-3"], 8),
        _ch(4, ["C-3"], 4),
    ]
    return build_track("SECTOR DRIFT", samples, [pat_a, pat_b], [0, 1])


def build_lane_wander_mod() -> bytes:
    samples = [_saw(52, "cruise_bass"), _saw(40), _pulse(46), _hat(30)]
    pat_a = [
        _ch(1, ["D-2", "C-2", "D-2", "A-1"], 8),
        _ch(2, ["D-3", "F-3", "A-3", "F-3"], 4),
        _ch(3, ["A-3", "D-3", "B-3", "A-3"], 8),
        _ch(4, ["C-3"], 2),
    ]
    pat_b = [
        _ch(1, ["G-2", "F-2", "G-2", "D-2"], 8),
        _ch(2, ["G-3", "B-3", "D-3", "B-3"], 4),
        _ch(3, ["D-3", "G-3", "A-3", "F-3"], 8),
        _ch(4, ["C-3"], 2),
    ]
    return build_track("LANE WANDERER", samples, [pat_a, pat_b], [0, 1])


def build_nebula_hum_mod() -> bytes:
    samples = [_sine_bass(48, "deep_bass"), _pad(), _bell(38), _hat(20)]
    pat_a = [
        _ch(1, ["F-1", "D-1", "A-1", "E-1"], 16),
        _ch(2, ["A-2", "C-3", "E-3", "G-3"], 16),
        _ch(3, ["B-3", "G-3", "E-3", "A-3"], 16),
        _ch(4, ["C-3"], 8),
    ]
    pat_b = [
        _ch(1, ["G-1", "E-1", "C-2", "D-2"], 16),
        _ch(2, ["G-2", "B-2", "D-3", "F-3"], 16),
        _ch(3, ["D-3", "B-3", "G-3", "E-3"], 16),
        _ch(4, ["C-3"], 8),
    ]
    return build_track("NEBULA HUM", samples, [pat_a, pat_b], [0, 1])


# --- POLICE mood: marching customs patrols & sirens --------------------------

def build_patrol_mod() -> bytes:
    samples = [_sine_bass(56), _saw(40), _pulse(50, "siren_lead"), _kick()]
    pat_a = [
        _ch(1, ["A-1", "A-1", "C-2", "G-1"], 4),
        _ch(2, ["E-3", "G-3"], 8),
        _ch(3, ["A-3", "E-3", "A-3", "G-3"], 8, 0x4, 0x42),
        _ch(4, ["C-2"], 4, 0xF, 4),
    ]
    pat_b = [
        _ch(1, ["F-1", "F-1", "A-1", "C-2"], 4),
        _ch(2, ["C-3", "E-3"], 8),
        _ch(3, ["G-3", "D-3", "G-3", "F-3"], 8, 0x4, 0x42),
        _ch(4, ["C-2"], 4, 0xF, 4),
    ]
    return build_track("FREEPORT PATROL", samples, [pat_a, pat_b], [0, 1])


def build_customs_sweep_mod() -> bytes:
    samples = [_saw(54, "sweep_bass"), _pulse(50, "sweep_siren"), _saw(38, "sweep_arp"), _snare()]
    pat_a = [
        _ch(1, ["F-1", "G-1", "A-1", "A#1"], 2),
        _ch(2, ["F-3", "A-3", "B-3", "A-3"], 4, 0x4, 0x42),
        _ch(3, ["A-2", "E-3"], 8),
        _ch(4, ["D-2"], 8, 0, 0, 4),
    ]
    pat_b = [
        _ch(1, ["C-2", "D-2", "D#2", "E-2"], 2),
        _ch(2, ["C-3", "E-3", "G-3", "E-3"], 4, 0x4, 0x42),
        _ch(3, ["G-2", "D-3"], 8),
        _ch(4, ["D-2"], 8, 0, 0, 4),
    ]
    return build_track("CUSTOMS SWEEP", samples, [pat_a, pat_b], [0, 1])


# --- TENSE mood: chase, red alert & pirate hunts ------------------------------

def build_red_alert_one_mod() -> bytes:
    samples = [_kick(), _snare(), _saw(56, "chase_bass2"), _pulse(50, "chase_siren")]
    pat_a = [
        _ch(1, ["C-2"], 4, 0xF, 4),
        _ch(2, ["D-2"], 4, 0, 0, 2),
        _ch(3, ["E-1", "E-1", "G-1", "A-1"], 2),
        _ch(4, ["E-3", "B-2", "G-3", "E-3"], 4),
    ]
    pat_b = [
        _ch(1, ["C-2"], 4, 0xF, 4),
        _ch(2, ["D-2"], 4, 0, 0, 2),
        _ch(3, ["F-1", "F-1", "A#1", "A-1"], 2),
        _ch(4, ["F-3", "C-3", "A#3", "F-3"], 4),
    ]
    return build_track("RED ALERT ONE", samples, [pat_a, pat_b], [0, 1, 0, 1])


def build_kobal_hunt_mod() -> bytes:
    samples = [_saw(56, "hunt_bass"), _pulse(46, "hunt_stab"), _saw(38, "hunt_arp"), _hat(30)]
    pat_a = [
        _ch(1, ["C-2", "C-2", "A#1", "A-1"], 4),
        _ch(2, ["C-3", "E-3", "G-3"], 8, 0xF, 6),
        _ch(3, ["A-2", "C-3", "E-3"], 8),
        _ch(4, ["C-3"], 2),
    ]
    pat_b = [
        _ch(1, ["G-1", "G-1", "F-1", "E-1"], 4),
        _ch(2, ["G-2", "B-2", "D-3"], 8, 0xF, 6),
        _ch(3, ["D-2", "G-2", "B-2"], 8),
        _ch(4, ["C-3"], 2),
    ]
    return build_track("KOBAL HUNT", samples, [pat_a, pat_b], [0, 1])


# --- DOCKED mood: lounge & night-drive at the hub -----------------------------

def build_dock_lounge_mod() -> bytes:
    samples = [_sine_bass(52, "lounge_bass"), _pulse(42, "lounge_chord"), _bell(36), _hat(24)]
    pat_a = [
        _ch(1, ["F-1", "D-1", "A-1", "G-1"], 8),
        _ch(2, ["A-2", "C-3", "E-3"], 16),
        _ch(3, ["A-3"], 16, 0, 0, 8),
        _ch(4, ["C-3"], 4),
    ]
    pat_b = [
        _ch(1, ["E-1", "C-2", "A-1", "D-2"], 8),
        _ch(2, ["G-2", "B-2", "D-3"], 16),
        _ch(3, ["G-3"], 16, 0, 0, 8),
        _ch(4, ["C-3"], 4),
    ]
    return build_track("DOCK LOUNGE", samples, [pat_a, pat_b], [0, 1])


def build_fm_nights_mod() -> bytes:
    samples = [_sine_bass(56), _saw(42), _pulse(48, "night_lead"), _kick()]
    pat_a = [
        _ch(1, ["A-1", "A-1", "F-1", "G-1"], 4),
        _ch(2, ["A-2", "C-3", "E-3", "A-3"], 4),
        _ch(3, ["E-3", "A-3", "B-3", "A-3"], 8, 0x4, 0x42),
        _ch(4, ["C-2"], 8, 0xF, 4),
    ]
    pat_b = [
        _ch(1, ["F-1", "F-1", "G-1", "A-1"], 4),
        _ch(2, ["F-2", "A-2", "C-3", "F-3"], 4),
        _ch(3, ["C-3", "F-3", "G-3", "C-3"], 8, 0x4, 0x42),
        _ch(4, ["C-2"], 8, 0xF, 4),
    ]
    return build_track("FM NIGHTS", samples, [pat_a, pat_b], [0, 1, 0, 1])


def generate_all(out_dir: pathlib.Path = OUT_DIR) -> list[pathlib.Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    targets = [
        # Bundled originals (kept filenames — referenced by tests & docs)
        (out_dir / "freeport_sector_original.mod", build_sector_mod()),
        (out_dir / "freeport_alert_original.mod", build_alert_mod()),
        # SECTOR mood
        (out_dir / "freeport_sector_drift.mod", build_sector_drift_mod()),
        (out_dir / "freeport_lane_wander.mod", build_lane_wander_mod()),
        (out_dir / "freeport_nebula_hum.mod", build_nebula_hum_mod()),
        # POLICE mood
        (out_dir / "freeport_patrol.mod", build_patrol_mod()),
        (out_dir / "freeport_customs_sweep.mod", build_customs_sweep_mod()),
        # TENSE mood
        (out_dir / "freeport_red_alert_one.mod", build_red_alert_one_mod()),
        (out_dir / "freeport_kobal_hunt.mod", build_kobal_hunt_mod()),
        # DOCKED mood
        (out_dir / "freeport_dock_lounge.mod", build_dock_lounge_mod()),
        (out_dir / "freeport_fm_nights.mod", build_fm_nights_mod()),
    ]
    written: list[pathlib.Path] = []
    for path, data in targets:
        assert len(data) < 24 * 1024, f"{path.name} exceeds 24 KB"
        path.write_bytes(data)
        written.append(path)
    return written


if __name__ == "__main__":
    for p in generate_all():
        print(f"Wrote {p} ({p.stat().st_size} bytes)")