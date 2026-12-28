"""Guards for the v0.0.1.3 playtest wave:

* Retro-FX / GFX settings layer (shader, autoload, presets, no-splash boot),
* the pitchable MOD instrument bank (source material must exist),
* regression guard: the Godot-4.7 reverb class name (EffectReverb killed the
  whole AudioManager autoload in the broken working tree — never again).
"""
from __future__ import annotations

import pathlib
import re
import struct

ROOT = pathlib.Path(__file__).resolve().parents[1]
GODOT = ROOT / "godot_project"
SHADER = GODOT / "assets" / "shaders" / "retro_screen.gdshader"
BUNDLED_MOD_DIR = GODOT / "assets" / "audio" / "mod"


def _read(path: pathlib.Path) -> str:
    return path.read_text(encoding="utf-8")


def _strip_comments(src: str, marker: str) -> str:
    """Remove comments so guards judge code, not prose."""
    return re.sub(re.escape(marker) + r".*$", "", src, flags=re.M)


def test_retro_shader_exists_with_all_uniforms() -> None:
    assert SHADER.exists(), "retro_screen.gdshader missing"
    src = _read(SHADER)
    for uniform in [
        "pixel_size",
        "scanline_strength",
        "scanline_period",
        "quantize_steps",
        "dither_strength",
        "vignette_strength",
        "aberration_px",
        "curvature",
        "screen_res",
    ]:
        assert uniform in src, f"shader missing uniform {uniform}"
    assert "hint_screen_texture" in src, "shader must sample the live screen"
    # 'return' inside fragment() is illegal in Godot's shading language —
    # keep the oob-mask pattern. (Comments may mention the word.)
    code = _strip_comments(src, "//")
    assert re.search(r"void\s+fragment\s*\(\)[^{]*\{[^}]*\breturn\b", code, re.S) is None


def test_retrofx_autoload_registered_and_splash_off() -> None:
    proj = _read(GODOT / "project.godot")
    assert 'RetroFx="*res://autoload/RetroFx.gd"' in proj, "RetroFx autoload not registered"
    assert "splash/visible=false" in proj, "boot splash must stay disabled (no Godot splash at game start)"
    assert "splash/visible=true" not in proj


def test_gamestate_gfx_defaults_and_presets() -> None:
    src = _read(GODOT / "autoload" / "GameState.gd")
    for key in [
        '"preset"',
        '"pixel_downscale"',
        '"scanlines"',
        '"color_steps"',
        '"dither"',
        '"vignette"',
        '"aberration"',
        '"curvature"',
    ]:
        assert key in src, f"gfx_config missing key {key}"
    for preset in ["clean", "amiga", "crt", "pixel90s"]:
        assert f'"{preset}":' in src, f"GFX_PRESETS missing {preset}"
    assert "func apply_gfx_preset" in src
    assert "func update_gfx_config" in src
    # Regression-Fix: Default-Start = CLEAN (100% scharfe HD-Lesbarkeit!), plus world_only UI-Schutz!
    assert '"preset": "clean"' in src, "default start preset must be clean for legible HUD"
    assert '"world_only": true' in src, "world_only UI protection must be enabled by default"
    assert "func save_settings" in src and "func load_settings" in src
    assert "SETTINGS_PATH" in src


def test_gfx_preset_tuning() -> None:
    """CRT preset bleibt als 80s-Look verfügbar (mit world_only-UI-Schutz)."""
    src = _read(GODOT / "autoload" / "GameState.gd")
    crt = src.split('"crt": {')[1].split("},")[0]
    assert '"pixel_downscale": 2' in crt
    assert '"scanlines":' in crt
    assert '"curvature":' in crt
    assert '"dither": 0.0' in crt


def test_eventbus_has_gfx_signal() -> None:
    src = _read(GODOT / "autoload" / "EventBus.gd")
    assert "signal gfx_config_changed" in src


def test_no_bare_effect_reverb_class_regression() -> None:
    """Godot 4.7.2 spells the bus reverb AudioEffectReverb — a bare EffectReverb
    is a parse error that takes the whole AudioManager autoload down. (Reverb is
    unused in the music bus since v0.0.1.3-clean, but the class-name guard stays.)"""
    src = _read(GODOT / "scripts" / "audio" / "ModSynthEngine.gd")
    code = _strip_comments(src, "#")
    assert re.search(r"(?<!Audio)\bEffectReverb\b", code) is None, "bare EffectReverb regression"


def test_instrument_bank_and_source_material() -> None:
    src = _read(GODOT / "scripts" / "audio" / "ModSampleSfx.gd")
    for slot in ["guitar_stab", "bass_pluck", "synth_lead"]:
        assert slot in src, f"instrument slot {slot} missing"
    assert "func play_instrument" in src
    assert "func play_note" in src
    assert "func play_motif" in src
    # The three preferred source tracks must ship with the game ...
    for fname in ["freeport_fm_alert_03.mod", "freeport_fm_dock_04.mod", "freeport_fm_sector_01.mod"]:
        assert (BUNDLED_MOD_DIR / fname).exists(), f"missing instrument source {fname}"
    # ... and actually contain the named sample material the harvester scores on.
    names_03 = _sample_names(BUNDLED_MOD_DIR / "freeport_fm_alert_03.mod")
    assert any("gitar" in n or "machine head" in n for n in names_03), "Machine-Head guitar material gone"
    names_04 = _sample_names(BUNDLED_MOD_DIR / "freeport_fm_dock_04.mod")
    assert any("franbass" in n for n in names_04), "franbass bass material gone"
    names_01 = _sample_names(BUNDLED_MOD_DIR / "freeport_fm_sector_01.mod")
    assert any("sixtease" in n or "heavysynth" in n or "r8-" in n for n in names_01), "synth lead material gone"


def _sample_names(mod_path: pathlib.Path) -> list[str]:
    """Minimal ProTracker sample-name dump (mirrors ModParser.gd header layout)."""
    buf = mod_path.read_bytes()
    sig = buf[1080:1084]
    nch = 4
    if sig == b"6CHN":
        nch = 6
    elif sig in (b"8CHN", b"OCTA", b"CD81", b"OKTA"):
        nch = 8
    n_samples = 31
    header_end = 1084
    len_off = 20 + n_samples * 30
    orders = [b & 0x7F for b in buf[len_off + 2: len_off + 130]]
    pcm_off = header_end + (max(orders) + 1) * 64 * nch * 4
    names: list[str] = []
    for i in range(n_samples):
        h = buf[20 + i * 30: 20 + (i + 1) * 30]
        name = h[:22].split(b"\x00")[0].decode("latin-1", "replace").strip()
        smp_len = struct.unpack(">H", h[22:24])[0] * 2
        if smp_len > 2:
            names.append(name.lower())
        pcm_off += smp_len
    return names


def test_gfx_modal_and_qa_hook_in_deck_and_flight() -> None:
    src = _read(GODOT / "scripts" / "world" / "deck_and_flight.gd")
    assert "_build_gfx_modal" in src
    assert "_gfx_cycle_buttons" in src
    assert "cli_open_gfx" in src, "QA hook --qa-open-gfx missing"
    qa = _read(GODOT / "autoload" / "QaCapture.gd")
    assert "--qa-open-gfx" in qa
    assert "--qa-gfx=" in qa