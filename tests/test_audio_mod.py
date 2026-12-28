"""Tests for ProTracker .mod fallback generator, local .mod parsing, mood mapping, and IP hygiene."""
from __future__ import annotations

import pathlib
import struct
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
TOOLS_DIR = ROOT / "tools"
BUNDLED_MOD_DIR = ROOT / "godot_project" / "assets" / "audio" / "mod"
LOCAL_MOD_DIR = pathlib.Path(r"g:\AgentHome\FREEPORT VECTOR\mod")

if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import generate_fallback_mods  # noqa: E402


MOOD_KEYWORDS = {
    "MENU": ["menu", "opener", "intro", "c64", "oldfield", "ommadawn"],
    "POLICE": ["polizei", "police", "zoll", "customs", "siren", "patrol"],
    "TENSE": ["terminator", "sine-ister", "bad voices", "davidian", "hyper", "black magic", "alert", "combat", "hunt"],
    "DOCKED": [
        "wonderful", "smalltown", "breathe", "oh yeah", "whisk", "basehead",
        "bass madness", "break free", "take on me", "ooops", "power",
        "dock", "lounge", "night", "harbor",
    ],
    "SECTOR": [
        "stardust", "light of day", "magnetic", "dr who", "chimera", "tenochtitlan",
        "oldfield", "wall", "sector", "drift", "lane", "wander", "nebula", "hum",
    ],
}

# Die komplette mitgelieferte FREEPORT-FM-Sammlung (Standard-Hoerbarerlebnis):
# 11 eigene Original-Kompositionen + 26 intern umbenannte Demoszene-/Amiga-Titel.
BUNDLED_TRACKS = [
    "freeport_sector_original.mod",
    "freeport_sector_drift.mod",
    "freeport_lane_wander.mod",
    "freeport_nebula_hum.mod",
    "freeport_patrol.mod",
    "freeport_customs_sweep.mod",
    "freeport_alert_original.mod",
    "freeport_red_alert_one.mod",
    "freeport_kobal_hunt.mod",
    "freeport_dock_lounge.mod",
    "freeport_fm_nights.mod",
    "freeport_fm_menu_01.mod",
    "freeport_fm_police_01.mod",
    "freeport_fm_alert_01.mod",
    "freeport_fm_alert_02.mod",
    "freeport_fm_alert_03.mod",
    "freeport_fm_alert_04.mod",
    "freeport_fm_alert_05.mod",
    "freeport_fm_alert_06.mod",
    "freeport_fm_dock_01.mod",
    "freeport_fm_dock_02.mod",
    "freeport_fm_dock_03.mod",
    "freeport_fm_dock_04.mod",
    "freeport_fm_dock_05.mod",
    "freeport_fm_dock_06.mod",
    "freeport_fm_dock_07.mod",
    "freeport_fm_dock_08.mod",
    "freeport_fm_dock_09.mod",
    "freeport_fm_dock_10.mod",
    "freeport_fm_dock_11.mod",
    "freeport_fm_sector_01.mod",
    "freeport_fm_sector_02.mod",
    "freeport_fm_sector_03.mod",
    "freeport_fm_sector_04.mod",
    "freeport_fm_sector_05.mod",
    "freeport_fm_sector_06.mod",
    "freeport_fm_sector_07.mod",
]

BUNDLED_MOODS = {
    "freeport_sector_original.mod": "SECTOR",
    "freeport_sector_drift.mod": "SECTOR",
    "freeport_lane_wander.mod": "SECTOR",
    "freeport_nebula_hum.mod": "SECTOR",
    "freeport_patrol.mod": "POLICE",
    "freeport_customs_sweep.mod": "POLICE",
    "freeport_alert_original.mod": "TENSE",
    "freeport_red_alert_one.mod": "TENSE",
    "freeport_kobal_hunt.mod": "TENSE",
    "freeport_dock_lounge.mod": "DOCKED",
    "freeport_fm_nights.mod": "DOCKED",
    "freeport_fm_menu_01.mod": "MENU",
    "freeport_fm_police_01.mod": "POLICE",
    "freeport_fm_alert_01.mod": "TENSE",
    "freeport_fm_alert_02.mod": "TENSE",
    "freeport_fm_alert_03.mod": "TENSE",
    "freeport_fm_alert_04.mod": "TENSE",
    "freeport_fm_alert_05.mod": "TENSE",
    "freeport_fm_alert_06.mod": "TENSE",
    "freeport_fm_dock_01.mod": "DOCKED",
    "freeport_fm_dock_02.mod": "DOCKED",
    "freeport_fm_dock_03.mod": "DOCKED",
    "freeport_fm_dock_04.mod": "DOCKED",
    "freeport_fm_dock_05.mod": "DOCKED",
    "freeport_fm_dock_06.mod": "DOCKED",
    "freeport_fm_dock_07.mod": "DOCKED",
    "freeport_fm_dock_08.mod": "DOCKED",
    "freeport_fm_dock_09.mod": "DOCKED",
    "freeport_fm_dock_10.mod": "DOCKED",
    "freeport_fm_dock_11.mod": "DOCKED",
    "freeport_fm_sector_01.mod": "SECTOR",
    "freeport_fm_sector_02.mod": "SECTOR",
    "freeport_fm_sector_03.mod": "SECTOR",
    "freeport_fm_sector_04.mod": "SECTOR",
    "freeport_fm_sector_05.mod": "SECTOR",
    "freeport_fm_sector_06.mod": "SECTOR",
    "freeport_fm_sector_07.mod": "SECTOR",
}


def parse_mod_header(buf: bytes) -> dict:
    """Minimal ProTracker / 15-sample Soundtracker parser mirroring ModParser.gd."""
    assert len(buf) >= 600, "MOD file too small"
    sig = buf[1080:1084] if len(buf) >= 1084 else b""
    sig_str = sig.decode("latin-1", "replace")
    nch = 0
    if sig in (b"M.K.", b"M!K!", b"M&K!", b"FLT4", b"4CHN", b"N.T."):
        nch = 4
    elif sig == b"6CHN":
        nch = 6
    elif sig in (b"8CHN", b"OCTA", b"CD81", b"OKTA"):
        nch = 8
    elif len(sig) == 4 and sig[2:] == b"CH" and sig[:2].isdigit():
        nch = int(sig[:2])
    elif len(sig) == 4 and sig[1:] == b"CHN" and sig[:1].isdigit():
        nch = int(sig[:1])

    if nch > 0:
        n_samples = 31
        header_end = 1084
        is_st15 = False
    else:
        songlen_guess = buf[470]
        assert 1 <= songlen_guess <= 128, f"Unsupported signature {sig!r}"
        n_samples = 15
        header_end = 600
        nch = 4
        is_st15 = True
        sig_str = "ST15"

    title = buf[:20].split(b"\x00")[0].decode("latin-1", "replace").strip()
    len_off = 20 + n_samples * 30
    song_length = buf[len_off]
    assert 1 <= song_length <= 128
    orders = [b & 0x7F for b in buf[len_off + 2 : len_off + 130]]
    num_patterns = max(orders) + 1
    pcm_off = header_end + num_patterns * 64 * nch * 4

    samples_used = 0
    for i in range(n_samples):
        h = buf[20 + i * 30 : 20 + (i + 1) * 30]
        smp_len = struct.unpack(">H", h[22:24])[0] * 2
        if smp_len > 2:
            samples_used += 1
        pcm_off += smp_len

    return {
        "title": title,
        "signature": sig_str,
        "channels": nch,
        "song_length": song_length,
        "num_patterns": num_patterns,
        "samples_used": samples_used,
        "is_st15": is_st15,
    }


def classify_mood(file_name: str, title: str = "") -> str:
    hay = (file_name + " " + title).lower()
    for mood in ("MENU", "POLICE", "TENSE", "DOCKED", "SECTOR"):
        if any(kw in hay for kw in MOOD_KEYWORDS[mood]):
            return mood
    return "SECTOR"


GENERATED_ORIGINALS = [
    "freeport_sector_original.mod",
    "freeport_sector_drift.mod",
    "freeport_lane_wander.mod",
    "freeport_nebula_hum.mod",
    "freeport_patrol.mod",
    "freeport_customs_sweep.mod",
    "freeport_alert_original.mod",
    "freeport_red_alert_one.mod",
    "freeport_kobal_hunt.mod",
    "freeport_dock_lounge.mod",
    "freeport_fm_nights.mod",
]


def test_fallback_mods_exist_and_are_valid() -> None:
    for name in BUNDLED_TRACKS:
        path = BUNDLED_MOD_DIR / name
        assert path.exists(), f"Missing bundled FREEPORT FM track: {path}"
        data = path.read_bytes()
        info = parse_mod_header(data)
        assert info["channels"] in (4, 6, 8)
        assert info["samples_used"] >= 1
        if name in GENERATED_ORIGINALS:
            # Rekomponierte Multi-Pattern-Originale mit echten Amiga-Samples (< 96 KB, 4-7 Instrumente).
            assert len(data) < 96 * 1024, f"{path.name} exceeds 96 KB ({len(data)} bytes)"
            assert info["signature"] == "M.K."
            assert info["channels"] == 4
            assert info["samples_used"] >= 4
            assert info["num_patterns"] >= 1
        else:
            # Autorisierte Demoszene-Titel: beliebiges CH-Format, praktische Obergrenze.
            assert len(data) < 4 * 1024 * 1024, f"{path.name} exceeds 4 MB ({len(data)} bytes)"


def test_bundled_soundtrack_mood_coverage() -> None:
    """Bundled-only-Standard: Jeder FREEPORT-FM-Titel muss in seine Ziel-Stimmung fallen."""
    buckets: dict[str, list[str]] = {"MENU": [], "POLICE": [], "TENSE": [], "DOCKED": [], "SECTOR": []}
    for fname, expected in BUNDLED_MOODS.items():
        path = BUNDLED_MOD_DIR / fname
        assert path.exists(), f"Missing bundled track {fname}"
        info = parse_mod_header(path.read_bytes())
        mood = classify_mood(fname, info["title"])
        assert mood == expected, f"{fname} classified as {mood}, expected {expected}"
        buckets[mood].append(fname)
    for mood, items in buckets.items():
        minimum = 1 if mood == "MENU" else 2
        assert len(items) >= minimum, f"Mood {mood} needs at least {minimum} bundled tracks (has {len(items)})"


def test_generator_is_deterministic(tmp_path: pathlib.Path) -> None:
    written = generate_fallback_mods.generate_all(tmp_path)
    # Nur die 11 eigenen Originale werden generiert; die 26 Demoszene-Titel sind
    # autorisierte gebündelte Kopien (nicht Teil des Generators).
    assert len(written) == len(GENERATED_ORIGINALS)
    for p in written:
        assert p.read_bytes() == (BUNDLED_MOD_DIR / p.name).read_bytes()


def test_local_26_mods_parse_and_map_moods() -> None:
    if not LOCAL_MOD_DIR.exists():
        return
    mod_files = sorted(p for p in LOCAL_MOD_DIR.iterdir() if p.is_file() and p.suffix.lower() == ".mod")
    if not mod_files:
        return
    mood_map: dict[str, list[str]] = {"MENU": [], "POLICE": [], "TENSE": [], "DOCKED": [], "SECTOR": []}
    for p in mod_files:
        info = parse_mod_header(p.read_bytes())
        assert info["channels"] in (4, 6, 8)
        assert info["samples_used"] >= 1
        mood = classify_mood(p.name, info["title"])
        mood_map[mood].append(p.name)

    for mood, items in mood_map.items():
        assert items, f"Mood {mood} has no mapped .mod tracks!"
    assert any("polizei" in name.lower() for name in mood_map["POLICE"]), "Eins Zwei Polizei must map to POLICE mood"


def test_audio_gd_files_clean_of_forbidden_ip() -> None:
    forbidden = [
        "futuron", "wing commander", "wc4", "m:tron", "space police", "syndicate",
        "gits", "ghost in the shell", "shadowrun", "starsector", "heatsig",
        "ostranauts", "bg3", "baldur", "cyberpunk 2077", "blade runner",
        "millennium falcon", "lego",
    ]
    files = [
        ROOT / "godot_project" / "scripts" / "audio" / "ModParser.gd",
        ROOT / "godot_project" / "scripts" / "audio" / "ModSynthEngine.gd",
        ROOT / "godot_project" / "scripts" / "audio" / "ModSampleSfx.gd",
        ROOT / "godot_project" / "autoload" / "AudioManager.gd",
        ROOT / "godot_project" / "scripts" / "ui" / "RadioWidget.gd",
    ]
    for f in files:
        assert f.exists(), f"Missing audio script: {f}"
        for line_no, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            stripped = line.strip()
            if stripped.startswith("#"):
                continue
            low = stripped.lower()
            for term in forbidden:
                assert term not in low, f"{f.name}:{line_no} contains forbidden term '{term}'"
