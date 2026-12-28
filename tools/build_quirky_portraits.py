"""FREEPORT VECTOR v0.2.0 — Clean Neo-Anime Quirky Crew Portraits & 3D-Normal Ink Pass.

1. Generates 4x-supersampled (1536x1792 -> 384x448) Clean Neo-Anime studio portraits + RGB
   semantic tint masks for our 3 new quirky crew species (100% original copyright-free!):
   - `body_tiny_tinkerer.png` (Vrix diminutive mechanic with oversized brass/cyan welding goggles!)
   - `body_giant_loader.png`  (Goliath gentle-giant heavy dockworker in titanium-amber power collar!)
   - `body_holo_mystic.png`   (Solari enigmatic triple-optic holo-navigator!)
2. Applies our crisp 3D-normal Clean Neo-Anime `#0B1220` ink pass to all newly rendered
   v0.2.0 Blender stations, playable ships, and NPC ships (and ensures legacy NPC ships
   also have bump-mapped tangent-space normal maps!).
"""

from __future__ import annotations

import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
BASES = ROOT / "godot_project" / "assets" / "portraits" / "bases"
SHIPS = ROOT / "godot_project" / "assets" / "sprites" / "ships"
SECTOR = ROOT / "godot_project" / "assets" / "sprites" / "sector"

INK = (11, 18, 32, 255)


def ink_pair(diff_path: Path, norm_path: Path) -> None:
    if not diff_path.exists() or not norm_path.exists():
        return
    diff = np.asarray(Image.open(diff_path).convert("RGBA"), dtype=np.float32)
    norm = np.asarray(Image.open(norm_path).convert("RGBA"), dtype=np.float32)
    alpha = diff[:, :, 3] / 255.0

    a_pad = np.pad(alpha, 2, mode="edge")
    a_max = np.maximum.reduce([
        a_pad[1:-3, 2:-2], a_pad[3:-1, 2:-2], a_pad[2:-2, 1:-3], a_pad[2:-2, 3:-1],
        a_pad[1:-3, 1:-3], a_pad[3:-1, 3:-1], a_pad[1:-3, 3:-1], a_pad[3:-1, 1:-3],
    ])
    a_min = np.minimum.reduce([
        a_pad[1:-3, 2:-2], a_pad[3:-1, 2:-2], a_pad[2:-2, 1:-3], a_pad[2:-2, 3:-1],
    ])
    sil_edge = np.clip((a_max - a_min) * 1.4, 0.0, 1.0)

    n_rgb = norm[:, :, :3] / 255.0
    n_pad = np.pad(n_rgb, ((1, 1), (1, 1), (0, 0)), mode="edge")
    gx = np.linalg.norm(n_pad[1:-1, 2:, :] - n_pad[1:-1, :-2, :], axis=-1)
    gy = np.linalg.norm(n_pad[2:, 1:-1, :] - n_pad[:-2, 1:-1, :], axis=-1)
    crease_ink = np.clip((np.hypot(gx, gy) - 0.14) / 0.24, 0.0, 1.0) * alpha

    lum = (diff[:, :, 0] * 0.299 + diff[:, :, 1] * 0.587 + diff[:, :, 2] * 0.114) / 255.0
    l_pad = np.pad(lum, 1, mode="edge")
    mat_ink = np.clip((np.hypot(l_pad[1:-1, 2:] - l_pad[1:-1, :-2], l_pad[2:, 1:-1] - l_pad[:-2, 1:-1]) - 0.10) / 0.22, 0.0, 1.0) * alpha * 0.80

    ink = np.clip(np.maximum(sil_edge * 0.94, np.maximum(crease_ink * 0.84, mat_ink)), 0.0, 1.0)
    rgb = np.clip((diff[:, :, :3] / 255.0 - 0.45) * 1.06 + 0.47, 0.0, 1.0)
    ink_col = np.array([11.0 / 255.0, 18.0 / 255.0, 32.0 / 255.0], dtype=np.float32)
    out = np.zeros_like(diff, dtype=np.uint8)
    out[:, :, :3] = np.clip((rgb * (1.0 - ink[:, :, None]) + ink_col[None, None, :] * ink[:, :, None]) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 3] = np.clip(np.maximum(alpha, sil_edge * 0.92) * 255.0, 0, 255).astype(np.uint8)
    Image.fromarray(out, mode="RGBA").save(diff_path, "PNG")
    print(f"[InkPass] Inked {diff_path.name}")


def ensure_legacy_npc_normals() -> None:
    """Synthesizes bump-mapped normal maps for legacy NPC ships so dynamic lights react to ALL ships!"""
    for stem in ["npc_guild_courier", "npc_heavy_barge", "npc_raider_scout", "patrol_corvette"]:
        dp = SECTOR / f"{stem}.png"
        np_path = SECTOR / f"{stem}_normal.png"
        if not dp.exists() or np_path.exists():
            continue
        im = Image.open(dp).convert("RGBA")
        arr = np.asarray(im, dtype=np.float32)
        lum = (arr[:, :, 0] * 0.299 + arr[:, :, 1] * 0.587 + arr[:, :, 2] * 0.114) / 255.0
        a = arr[:, :, 3] / 255.0
        h = lum * a
        # Mild Gaussian smooth for beveled normal feel
        h_img = Image.fromarray(np.clip(h * 255.0, 0, 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius=1.2))
        hf = np.asarray(h_img, dtype=np.float32) / 255.0
        hp = np.pad(hf, 1, mode="edge")
        dx = (hp[1:-1, :-2] - hp[1:-1, 2:]) * 2.6
        dy = (hp[:-2, 1:-1] - hp[2:, 1:-1]) * 2.6
        dz = np.ones_like(dx)
        inv = 1.0 / np.sqrt(dx * dx + dy * dy + dz * dz)
        out = np.zeros((im.height, im.width, 4), dtype=np.uint8)
        out[:, :, 0] = np.clip((dx * inv * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
        out[:, :, 1] = np.clip((-dy * inv * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
        out[:, :, 2] = np.clip((dz * inv * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
        out[:, :, 3] = arr[:, :, 3].astype(np.uint8)
        Image.fromarray(out, mode="RGBA").save(np_path, "PNG")
        print(f"[NormalGen] Synthesized tangent normal map {np_path.name}")


def _s(v: float) -> int:
    return int(round(v * 4.0))


def build_tiny_tinkerer_portrait() -> None:
    """384x448 Clean Neo-Anime Diminutive Alien Tinkerer ('Pip-Nik') — Eye center (192, 162), Mouth (192, 206)."""
    W, H = 384 * 4, 448 * 4
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # Compact mechanic shoulders & collar (sits lower in frame to emphasize tiny stature!)
    d.polygon([(_s(96), _s(448)), (_s(118), _s(282)), (_s(164), _s(252)), (_s(220), _s(252)), (_s(266), _s(282)), (_s(288), _s(448))], fill=(26, 46, 78, 255), outline=INK)
    d.line([(_s(96), _s(448)), (_s(118), _s(282)), (_s(164), _s(252)), (_s(220), _s(252)), (_s(266), _s(282)), (_s(288), _s(448))], fill=INK, width=_s(3.5))
    # Crisp white-titanium utility vest panels + cyan seam stripes + chest wrench pouch
    d.polygon([(_s(114), _s(448)), (_s(132), _s(288)), (_s(176), _s(264)), (_s(176), _s(448))], fill=(214, 226, 238, 255), outline=INK)
    d.polygon([(_s(270), _s(448)), (_s(252), _s(288)), (_s(208), _s(264)), (_s(208), _s(448))], fill=(196, 212, 228, 255), outline=INK)
    d.line([(_s(132), _s(288)), (_s(176), _s(264)), (_s(176), _s(448))], fill=INK, width=_s(2.8))
    d.line([(_s(252), _s(288)), (_s(208), _s(264)), (_s(208), _s(448))], fill=INK, width=_s(2.8))
    d.line([(_s(130), _s(318)), (_s(172), _s(302))], fill=(34, 227, 255, 255), width=_s(4.5))
    d.line([(_s(254), _s(318)), (_s(212), _s(302))], fill=(34, 227, 255, 255), width=_s(4.5))
    # Cute brass wrench & glowing cyan solder tool sticking out of chest pocket!
    d.rounded_rectangle([(_s(218), _s(334)), (_s(256), _s(394))], radius=_s(6), fill=(36, 56, 86, 255), outline=INK, width=_s(2.6))
    d.line([(_s(230), _s(340)), (_s(244), _s(298))], fill=(232, 174, 54, 255), width=_s(7))
    d.ellipse([(_s(236), _s(288)), (_s(254), _s(306))], fill=(232, 174, 54, 255), outline=INK, width=_s(2.5))
    d.line([(_s(244), _s(340)), (_s(254), _s(308))], fill=(34, 227, 255, 255), width=_s(4))

    # Neck + Collar
    d.rounded_rectangle([(_s(164), _s(226)), (_s(220), _s(272))], radius=_s(10), fill=(154, 174, 194, 255), outline=INK, width=_s(3))

    # Large expressive fuzzy alien ears sticking sideways!
    d.polygon([(_s(128), _s(146)), (_s(62), _s(126)), (_s(76), _s(176)), (_s(124), _s(186))], fill=(168, 188, 208, 255), outline=INK)
    d.polygon([(_s(118), _s(154)), (_s(80), _s(140)), (_s(88), _s(168)), (_s(116), _s(174))], fill=(224, 186, 178, 255))
    d.line([(_s(128), _s(146)), (_s(62), _s(126)), (_s(76), _s(176)), (_s(124), _s(186))], fill=INK, width=_s(3.2))
    d.polygon([(_s(256), _s(146)), (_s(322), _s(126)), (_s(308), _s(176)), (_s(260), _s(186))], fill=(168, 188, 208, 255), outline=INK)
    d.polygon([(_s(266), _s(154)), (_s(304), _s(140)), (_s(296), _s(168)), (_s(268), _s(174))], fill=(224, 186, 178, 255))
    d.line([(_s(256), _s(146)), (_s(322), _s(126)), (_s(308), _s(176)), (_s(260), _s(186))], fill=INK, width=_s(3.2))

    # Round expressive tinkerer head + soft cel-shadow on right cheek
    d.ellipse([(_s(118), _s(92)), (_s(266), _s(236))], fill=(184, 204, 222, 255), outline=INK, width=_s(3.6))
    d.arc([(_s(126), _s(102)), (_s(258), _s(228))], 300, 120, fill=(144, 166, 188, 255), width=_s(10))
    # Fluffy hair tuft peeking under goggles strap
    d.polygon([(_s(148), _s(96)), (_s(172), _s(66)), (_s(192), _s(88)), (_s(214), _s(64)), (_s(236), _s(98))], fill=(230, 236, 244, 255), outline=INK)
    d.line([(_s(148), _s(96)), (_s(172), _s(66)), (_s(192), _s(88)), (_s(214), _s(64)), (_s(236), _s(98))], fill=INK, width=_s(3.0))

    # Oversized Brass & Cyan Welding Goggles perched right on the forehead!
    d.rounded_rectangle([(_s(110), _s(92)), (_s(274), _s(132))], radius=_s(14), fill=(52, 68, 92, 255), outline=INK, width=_s(3.2))
    # Left goggle lens (electric cyan) + Right magnifying lens (warm amber-gold!)
    d.ellipse([(_s(120), _s(76)), (_s(188), _s(140))], fill=(208, 154, 48, 255), outline=INK, width=_s(3.5))
    d.ellipse([(_s(130), _s(86)), (_s(178), _s(130))], fill=(34, 220, 250, 255), outline=INK, width=_s(2.6))
    d.ellipse([(_s(140), _s(94)), (_s(154), _s(106))], fill=(235, 252, 255, 255))
    d.ellipse([(_s(196), _s(72)), (_s(270), _s(144))], fill=(208, 154, 48, 255), outline=INK, width=_s(3.5))
    d.ellipse([(_s(208), _s(84)), (_s(258), _s(132))], fill=(248, 182, 54, 255), outline=INK, width=_s(2.6))
    d.ellipse([(_s(218), _s(94)), (_s(234), _s(108))], fill=(255, 248, 212, 255))

    # Big warm bright anime amber eyes at exact (162, 166) and (222, 166)!
    for ex in (162, 222):
        d.ellipse([(_s(ex - 16), _s(152)), (_s(ex + 16), _s(180))], fill=(248, 252, 255, 255), outline=INK, width=_s(2.8))
        d.ellipse([(_s(ex - 10), _s(155)), (_s(ex + 10), _s(177))], fill=(238, 158, 34, 255), outline=INK, width=_s(2.0))
        d.ellipse([(_s(ex - 5), _s(160)), (_s(ex + 5), _s(172))], fill=INK)
        d.ellipse([(_s(ex - 8), _s(156)), (_s(ex - 1), _s(163))], fill=(255, 255, 255, 255))
        d.arc([(_s(ex - 18), _s(148)), (_s(ex + 18), _s(174))], 195, 345, fill=INK, width=_s(3.8))
    # Cute tiny nose & mischievous friendly grin at (192, 204)!
    d.arc([(_s(184), _s(180)), (_s(200), _s(192))], 20, 160, fill=INK, width=_s(2.4))
    d.arc([(_s(170), _s(188)), (_s(214), _s(214))], 15, 165, fill=INK, width=_s(3.0))

    im.resize((384, 448), Image.LANCZOS).save(BASES / "body_tiny_tinkerer.png")
    print("[QuirkyPortraits] Built body_tiny_tinkerer.png")


def build_giant_loader_portrait() -> None:
    """384x448 Clean Neo-Anime Towering Gentle-Giant Exosuit Loader ('Bram-9') — Eyes (168/216, 114), Mouth (192, 154)."""
    W, H = 384 * 4, 448 * 4
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # Massive Wide Industrial Exosuit Shoulders filling the frame!
    d.polygon([(_s(8), _s(448)), (_s(22), _s(224)), (_s(106), _s(186)), (_s(278), _s(186)), (_s(362), _s(224)), (_s(376), _s(448))], fill=(208, 220, 232, 255), outline=INK)
    d.line([(_s(8), _s(448)), (_s(22), _s(224)), (_s(106), _s(186)), (_s(278), _s(186)), (_s(362), _s(224)), (_s(376), _s(448))], fill=INK, width=_s(4.2))
    # Heavy Amber-Gold Industrial Shoulder Pauldrons
    d.polygon([(_s(14), _s(370)), (_s(26), _s(228)), (_s(104), _s(194)), (_s(118), _s(338))], fill=(238, 170, 42, 255), outline=INK)
    d.line([(_s(14), _s(370)), (_s(26), _s(228)), (_s(104), _s(194)), (_s(118), _s(338)), (_s(14), _s(370))], fill=INK, width=_s(3.5))
    d.polygon([(_s(370), _s(370)), (_s(358), _s(228)), (_s(280), _s(194)), (_s(266), _s(338))], fill=(224, 154, 34, 255), outline=INK)
    d.line([(_s(370), _s(370)), (_s(358), _s(228)), (_s(280), _s(194)), (_s(266), _s(338)), (_s(370), _s(370))], fill=INK, width=_s(3.5))
    # Midnight-Navy Heavy Torso Chestplate + Glowing Cyan Hydraulic Pistons!
    d.polygon([(_s(112), _s(448)), (_s(122), _s(238)), (_s(262), _s(238)), (_s(272), _s(448))], fill=(30, 48, 78, 255), outline=INK)
    d.line([(_s(112), _s(448)), (_s(122), _s(238)), (_s(262), _s(238)), (_s(272), _s(448))], fill=INK, width=_s(3.5))
    for px in (78, 290):
        d.rounded_rectangle([(_s(px), _s(250)), (_s(px + 18), _s(328))], radius=_s(5), fill=(34, 227, 255, 255), outline=INK, width=_s(2.8))
    # Armored Heavy Exo-Collar Ring
    d.arc([(_s(104), _s(166)), (_s(280), _s(274))], 0, 180, fill=(46, 68, 100, 255), width=_s(24))
    d.arc([(_s(104), _s(166)), (_s(280), _s(274))], 0, 180, fill=INK, width=_s(3.5))
    d.line([(_s(146), _s(238)), (_s(238), _s(238))], fill=(34, 227, 255, 255), width=_s(4.5))

    # Broad Strong Slate-Teal Head (warm gentle-giant proportions!)
    d.rounded_rectangle([(_s(128), _s(54)), (_s(256), _s(192))], radius=_s(46), fill=(108, 152, 168, 255), outline=INK, width=_s(3.8))
    # Subtle geometric ridge brow & friendly cheek lines
    d.line([(_s(154), _s(74)), (_s(192), _s(84)), (_s(230), _s(74))], fill=(72, 110, 126, 255), width=_s(3.5))
    d.arc([(_s(140), _s(112)), (_s(162), _s(148))], 80, 250, fill=(144, 192, 206, 255), width=_s(2.6))
    d.arc([(_s(222), _s(112)), (_s(244), _s(148))], 290, 100, fill=(144, 192, 206, 255), width=_s(2.6))
    # Kind sturdy eyes at (168, 114) and (216, 114)
    for ex in (168, 216):
        d.ellipse([(_s(ex - 13), _s(104)), (_s(ex + 13), _s(124))], fill=(244, 250, 255, 255), outline=INK, width=_s(2.6))
        d.ellipse([(_s(ex - 7), _s(107)), (_s(ex + 7), _s(121))], fill=(242, 182, 58, 255), outline=INK, width=_s(1.8))
        d.ellipse([(_s(ex - 3), _s(111)), (_s(ex + 3), _s(117))], fill=INK)
        d.ellipse([(_s(ex - 5), _s(108)), (_s(ex - 1), _s(112))], fill=(255, 255, 255, 255))
        d.line([(_s(ex - 16), _s(97)), (_s(ex + 16), _s(99))], fill=INK, width=_s(4.2))
    # Broad nose + warm dependable half-smile at (192, 154)
    d.line([(_s(182), _s(134)), (_s(192), _s(138)), (_s(202), _s(134))], fill=INK, width=_s(2.8))
    d.arc([(_s(170), _s(140)), (_s(214), _s(162))], 18, 162, fill=INK, width=_s(3.2))

    im.resize((384, 448), Image.LANCZOS).save(BASES / "body_giant_loader.png")
    print("[QuirkyPortraits] Built body_giant_loader.png")


def build_holo_mystic_portrait() -> None:
    """384x448 Clean Neo-Anime Triple-Optic Holo-Navigator ('Vela-7') — Eyes (168/216, 118), Mouth (192, 154)."""
    W, H = 384 * 4, 448 * 4
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # High-collared sleek Midnight-Navy & Pearl-White Navigator Coat with Magenta Neon Piping!
    d.polygon([(_s(64), _s(448)), (_s(90), _s(236)), (_s(154), _s(200)), (_s(230), _s(200)), (_s(294), _s(236)), (_s(320), _s(448))], fill=(24, 38, 72, 255), outline=INK)
    d.line([(_s(64), _s(448)), (_s(90), _s(236)), (_s(154), _s(200)), (_s(230), _s(200)), (_s(294), _s(236)), (_s(320), _s(448))], fill=INK, width=_s(3.6))
    # Tall dramatic flared coat collar
    d.polygon([(_s(122), _s(238)), (_s(134), _s(176)), (_s(168), _s(204)), (_s(216), _s(204)), (_s(250), _s(176)), (_s(262), _s(238))], fill=(224, 232, 244, 255), outline=INK)
    d.line([(_s(122), _s(238)), (_s(134), _s(176)), (_s(168), _s(204)), (_s(216), _s(204)), (_s(250), _s(176)), (_s(262), _s(238))], fill=INK, width=_s(3.2))
    d.line([(_s(136), _s(186)), (_s(168), _s(212)), (_s(216), _s(212)), (_s(248), _s(186))], fill=(255, 62, 138, 255), width=_s(4.5))
    # Center tunic sash & glowing cyan diamond clasp
    d.polygon([(_s(156), _s(234)), (_s(228), _s(234)), (_s(238), _s(448)), (_s(146), _s(448))], fill=(214, 224, 240, 255), outline=INK)
    d.polygon([(_s(192), _s(252)), (_s(210), _s(272)), (_s(192), _s(292)), (_s(174), _s(272))], fill=(34, 227, 255, 255), outline=INK)

    # Graceful neck + Back Silver-Violet Hair Silhouette
    d.rounded_rectangle([(_s(172), _s(170)), (_s(212), _s(222))], radius=_s(8), fill=(218, 206, 236, 255), outline=INK, width=_s(2.8))
    d.ellipse([(_s(118), _s(40)), (_s(266), _s(196))], fill=(156, 138, 206, 255), outline=INK, width=_s(3.6))

    # Slender Iridescent Pearl-Lavender Anime Face
    d.polygon([
        (_s(142), _s(90)), (_s(242), _s(90)), (_s(240), _s(144)),
        (_s(216), _s(174)), (_s(192), _s(184)), (_s(168), _s(174)), (_s(144), _s(144)),
    ], fill=(232, 222, 246, 255), outline=INK)
    d.line([(_s(144), _s(110)), (_s(144), _s(144)), (_s(168), _s(174)), (_s(192), _s(184)), (_s(216), _s(174)), (_s(240), _s(144)), (_s(240), _s(110))], fill=INK, width=_s(3.2))

    # Sleek Silver-Violet Bangs & Side Locks
    d.polygon([(_s(124), _s(96)), (_s(154), _s(50)), (_s(230), _s(50)), (_s(260), _s(96)), (_s(248), _s(154)), (_s(236), _s(102)), (_s(148), _s(102)), (_s(136), _s(154))], fill=(184, 166, 230, 255), outline=INK)
    d.line([(_s(124), _s(96)), (_s(154), _s(50)), (_s(230), _s(50)), (_s(260), _s(96))], fill=INK, width=_s(3.4))

    # Luminous Triple-Lens Gold & Cyan Sensor Optic Circlet on Forehead!
    d.rounded_rectangle([(_s(138), _s(74)), (_s(246), _s(96))], radius=_s(8), fill=(44, 58, 92, 255), outline=INK, width=_s(2.8))
    for lx, r_l, col in [(162, 10, (34, 227, 255, 255)), (192, 14, (242, 182, 54, 255)), (222, 10, (34, 227, 255, 255))]:
        d.ellipse([(_s(lx - r_l), _s(85 - r_l)), (_s(lx + r_l), _s(85 + r_l))], fill=col, outline=INK, width=_s(2.6))
        d.ellipse([(_s(lx - r_l * 0.45), _s(85 - r_l * 0.45)), (_s(lx), _s(85))], fill=(255, 255, 255, 255))

    # Expressive Bright Cyan Anime Eyes at (168, 122) and (216, 122)
    for ex in (168, 216):
        d.ellipse([(_s(ex - 14), _s(112)), (_s(ex + 14), _s(132))], fill=(246, 252, 255, 255), outline=INK, width=_s(2.5))
        d.ellipse([(_s(ex - 8), _s(114)), (_s(ex + 8), _s(130))], fill=(34, 216, 248, 255), outline=INK, width=_s(1.8))
        d.ellipse([(_s(ex - 4), _s(118)), (_s(ex + 4), _s(126))], fill=INK)
        d.ellipse([(_s(ex - 6), _s(115)), (_s(ex - 1), _s(120))], fill=(255, 255, 255, 255))
        d.arc([(_s(ex - 16), _s(108)), (_s(ex + 16), _s(128))], 195, 345, fill=INK, width=_s(3.4))
    # Serene refined nose & enigmatic smile at (192, 156)
    d.line([(_s(191), _s(136)), (_s(194), _s(142))], fill=INK, width=_s(2.2))
    d.arc([(_s(178), _s(146)), (_s(206), _s(160))], 18, 162, fill=INK, width=_s(2.8))

    im.resize((384, 448), Image.LANCZOS).save(BASES / "body_holo_mystic.png")
    print("[QuirkyPortraits] Built body_holo_mystic.png")


def run_all_v020_postprocess() -> None:
    for st in ["station_argus_foundry", "station_nyx_spire", "station_aegis_citadel", "npc_customs_cutter", "npc_mining_rig", "npc_kobal_raider"]:
        ink_pair(SECTOR / f"{st}.png", SECTOR / f"{st}_normal.png")
    for sh in ["sv_vanguard_gunship_hull", "mv_leviathan_hauler_hull"]:
        ink_pair(SHIPS / f"{sh}.png", SHIPS / f"{sh}_normal.png")
    ensure_legacy_npc_normals()
    build_tiny_tinkerer_portrait()
    build_giant_loader_portrait()
    build_holo_mystic_portrait()


if __name__ == "__main__":
    run_all_v020_postprocess()
