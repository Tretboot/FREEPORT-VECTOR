"""Tests for the intro-credits data file (data/mod_credits.json)."""
from __future__ import annotations

import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[1]
CREDITS = ROOT / "godot_project" / "data" / "mod_credits.json"
BUNDLED_MOD_DIR = ROOT / "godot_project" / "assets" / "audio" / "mod"


def test_credits_file_exists_and_valid_json() -> None:
    assert CREDITS.exists(), "data/mod_credits.json fehlt — tools/generate_mod_credits.py ausführen"
    data = json.loads(CREDITS.read_text(encoding="utf-8"))
    assert isinstance(data.get("tracks"), list)


def test_credits_cover_all_bundled_tracks() -> None:
    data = json.loads(CREDITS.read_text(encoding="utf-8"))
    tracks = data["tracks"]
    assert len(tracks) == 37, f"erwartet 37 Credits, gefunden {len(tracks)}"
    bundled = {p.name for p in BUNDLED_MOD_DIR.glob("*.mod")}
    credited = {t["file"] for t in tracks}
    assert credited == bundled, f"Abweichung: nur-credits={credited - bundled} nur-bundled={bundled - credited}"


def test_credits_have_titles() -> None:
    data = json.loads(CREDITS.read_text(encoding="utf-8"))
    for t in data["tracks"]:
        assert t.get("title", "").strip(), f"Track ohne Titel: {t['file']}"
        if not t.get("original"):
            # Demoszene-Tracks sollten idealerweise einen Artist- oder Titel-Hinweis tragen
            assert t.get("title"), t["file"]


def test_originals_attributed_to_tretboot() -> None:
    data = json.loads(CREDITS.read_text(encoding="utf-8"))
    originals = [t for t in data["tracks"] if t.get("original")]
    assert len(originals) == 11, f"erwartet 11 Original-Tracks, gefunden {len(originals)}"
    for t in originals:
        assert t.get("artist") == "TRETBOOT", f"Original nicht TRETBOOT zugeordnet: {t['file']}"
