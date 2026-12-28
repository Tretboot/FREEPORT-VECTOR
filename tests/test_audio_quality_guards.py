"""Audio-quality regression guards (v0.0.1.3 clean release).

The playtest reported "komplett kaputt / übersteuert / Störknacken": root causes
were (a) signed bytes written into Godot's UNSIGNED-decoded FORMAT_8_BITS WAVs,
(b) vocal samples harvested into noise slots ("You know what?" as rcs_puff),
(c) stacked engine layers without interior damping, (d) unvalidated music-bus
effects. These guards lock the fixes in.
"""
from __future__ import annotations

import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[1]
GODOT = ROOT / "godot_project"
SFX = GODOT / "scripts" / "audio" / "ModSampleSfx.gd"
SYNTH = GODOT / "scripts" / "audio" / "ModSynthEngine.gd"
AMGR = GODOT / "autoload" / "AudioManager.gd"


def _read(p: pathlib.Path) -> str:
    return p.read_text(encoding="utf-8")


def test_wav_output_is_16_bit_signed() -> None:
    """Godot decodes FORMAT_8_BITS as unsigned; signed writes => crackle/DC."""
    src = _read(SFX)
    assert "FORMAT_16_BITS" in src, "ModSampleSfx must emit 16-bit signed WAVs"
    assert ".FORMAT_8_BITS" not in src, "8-bit WAV output regressed (unsigned decode => crackle)"


def test_noise_slots_are_hint_gated() -> None:
    src = _read(SFX)
    for slot in ["rcs_puff", "radio_static", "comms_blip", "ui_click", "radar_ping"]:
        assert f'"{slot}"' in src
    assert "HINT_REQUIRED_SLOTS" in src, "hint gate for noise slots missing"
    # bare "hat" hint (matched "whAT?" -> vocal samples) must be gone
    assert '"hat",' not in src, "bare 'hat' hint regressed (vocal crackle guard)"


def test_master_limiter_safety_net() -> None:
    syn = _read(SYNTH)
    amgr = _read(AMGR)
    assert "ensure_master_limiter" in syn
    assert "ceiling_db" in syn
    assert "ModSynthEngine.ensure_master_limiter()" in amgr


def test_music_bus_is_plain_v0012_chain() -> None:
    """No reverb / zoom-LPF bus effects on ModMusic (playtest-rejected)."""
    syn = _read(SYNTH)
    body = syn.split("static func ensure_bus")[1].split("func set_paula_filter")[0]
    assert "AudioEffectReverb" not in body
    assert "zoom_lpf" not in body
    assert body.count("add_bus_effect") == 1, "ModMusic bus must carry exactly one effect (Paula LPF)"