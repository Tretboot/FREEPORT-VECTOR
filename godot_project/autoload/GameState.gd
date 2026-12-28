extends Node
## Central persistent game state: Captain profile (BG3-decoupled identity, morphology,
## skills, cyberware cap), ship livery, flight/controls settings, credits & wanted state.

var credits: int = 14250
var wanted_stars: int = 0
var transponder_active: bool = false
var active_ship_id: String = "mv_kestrel_7"
var active_livery_id: String = "kestrel_polar"
var game_paused: bool = false

# Controls & Accessibility Settings (Keyboard/Mouse + Gamepad Controller)
var controls_config: Dictionary = {
	"flight_steering": "cursor_steer", # "cursor_steer" | "direct_rcs"
	"interior_wasd_mode": "captain_move", # "captain_move" | "camera_pan"
	"gamepad_enabled": true,
	"gamepad_deadzone": 0.22,
	"auto_align_interior_camera": true,
	"show_secret_overlay": true,
}

# Graphics & Retro-FX (80er/90er-Look: Downscale, Scanlines, Farbtiefe+Dithering,
# Vignette, Chroma-Versatz, CRT-Krümmung). Gesteuert vom RetroFx-Autoload
# (Vollbild-Nachbearbeitung über allen Szenen).
# Playtest-Wunsch v0.0.1.3: Start-Look = CRT 80S (Scanlines STRK, Vignette,
# Chroma sanft, Krümmung subtil) MIT 2x-Downscale.
var gfx_config: Dictionary = {
	"preset": "crt",        # "clean" | "amiga" | "crt" | "pixel90s" | "custom"
	"pixel_downscale": 2,   # 1 = aus | 2..4 = Downscale-Faktor
	"scanlines": 0.45,      # 0..1 Stärke (STRK-Stufe)
	"color_steps": 0.0,     # 0 = aus | 5..10 Quantisierungsstufen pro Kanal
	"dither": 0.0,          # 0..1 geordnetes Bayer-4x4-Dithering
	"vignette": 0.3,        # 0..1
	"aberration": 0.7,      # chromatischer Versatz in px (SANFT)
	"curvature": 0.02,      # Ballungskrümmung (SUBTIL)
}

## Fertig abgestimmte Looks (Werte deckungsgleich mit den RetroFx-Uniformen).
## v0.0.1.3-Feinschliff: CRT = der gelobte Playtest-Look + 2x-Downscale;
## Dither-Presets (amiga/pixel90s) überarbeitet — weniger Dither/Raster,
## dafür sauberere Quantisierung, damit es nicht nach Rauschen aussieht.
const GFX_PRESETS: Dictionary = {
	"clean": {
		"pixel_downscale": 1, "scanlines": 0.0, "color_steps": 0.0,
		"dither": 0.0, "vignette": 0.0, "aberration": 0.0, "curvature": 0.0,
	},
	"amiga": {
		"pixel_downscale": 2, "scanlines": 0.12, "color_steps": 7.0,
		"dither": 0.30, "vignette": 0.12, "aberration": 0.0, "curvature": 0.0,
	},
	"crt": {
		"pixel_downscale": 2, "scanlines": 0.45, "color_steps": 0.0,
		"dither": 0.0, "vignette": 0.30, "aberration": 0.7, "curvature": 0.02,
	},
	"pixel90s": {
		"pixel_downscale": 2, "scanlines": 0.18, "color_steps": 6.0,
		"dither": 0.35, "vignette": 0.15, "aberration": 0.0, "curvature": 0.0,
	},
}

# Default Captain Profile (immediately playable even when skipping CharGen via CLI QA)
var captain: Dictionary = {
	"name": "Nova",
	"callsign": "KESTREL-01",
	"species_id": "human",
	"morphology_id": "arms_2",
	"body_type_id": "androgynous",
	"pronoun_id": "they",
	"custom_pronouns": {"nom": "dey", "dat": "denen", "poss": "deren", "title": "Capt."},
	"voice_id": "soft",
	"hairstyle_id": "tousled_anime",
	"hair_color_hex": "#38C6FF",
	"facial_hair_id": "none",
	"face_id": "sharp_smirk",
	"face_width": 1.0,
	"face_height": 1.0,
	"shoulder_width": 1.0,
	"skin_hex": "#F4D4BC",
	"outfit_primary_hex": "#DCE6F0",
	"outfit_trim_hex": "#22E3FF",
	"skills": {
		"charisma": 4,
		"piloting": 4,
		"engineering": 3,
		"physique": 2,
		"subterfuge": 4,
		"tactics": 2,
	},
	"installed_cyberware": [],
	"capacity_shards": 0,
}


func set_captain_profile(profile: Dictionary) -> void:
	captain = profile.duplicate(true)
	EventBus.captain_created.emit(captain)


func get_species() -> Dictionary:
	return DataRegistry.get_by_id("species", str(captain.get("species_id", "human")))


func get_morphology() -> Dictionary:
	return DataRegistry.get_by_id("morphology", str(captain.get("morphology_id", "arms_2")))


func get_arm_skill_cost(species_id: String, morphology_id: String) -> int:
	var sp := DataRegistry.get_by_id("species", species_id)
	var morph := DataRegistry.get_by_id("morphology", morphology_id)
	var base_cost := int(morph.get("base_skill_cost", 0))
	if base_cost <= 0:
		return 0
	var discount := int(sp.get("arm_cost_discount", 0))
	return maxi(0, base_cost - discount)


func get_captain_max_carry_kg() -> float:
	var sp := get_species()
	var morph := get_morphology()
	var phys := int(captain.get("skills", {}).get("physique", 2))
	var base_kg := float(sp.get("base_carry_kg", 55)) + float(phys) * 10.0
	return base_kg * float(morph.get("carry_multiplier", 1.0))


func get_captain_cyberware_cap() -> int:
	var cw := DataRegistry.get_catalog("cyberware")
	var sp := get_species()
	var eng := int(captain.get("skills", {}).get("engineering", 2))
	var base_cap := int(cw.get("base_capacity", 20))
	var per_eng := int(cw.get("engineering_per_point", 3))
	return base_cap + int(sp.get("cyberware_cap_bonus", 0)) + eng * per_eng + int(captain.get("capacity_shards", 0))


func get_captain_customs_heat() -> float:
	var sp := get_species()
	var morph := get_morphology()
	return float(sp.get("customs_heat_base", 0.0)) + float(morph.get("customs_heat_add", 0.0))


func format_pronoun_sample(profile: Dictionary) -> String:
	var cname := str(profile.get("name", "Nova"))
	var pid := str(profile.get("pronoun_id", "they"))
	var pr := _resolve_pronouns(pid, profile.get("custom_pronouns", {}), cname)
	return "Funk: \"%s %s? %s darf andocken – schick %s die Frachtliste.\"" % [
		pr["title"], cname, pr["nom"].capitalize(), pr["dat"]
	]


func _resolve_pronouns(pid: String, custom: Dictionary, cname: String) -> Dictionary:
	if pid == "custom":
		return {
			"nom": str(custom.get("nom", "xier")),
			"dat": str(custom.get("dat", "xiesem")),
			"poss": str(custom.get("poss", "xieser")),
			"title": str(custom.get("title", "Capt.")),
		}
	for entry in DataRegistry.get_list("appearance_presets", "pronouns"):
		if str(entry.get("id", "")) == pid:
			return {
				"nom": str(entry.get("nom", "dey")).replace("{name}", cname),
				"dat": str(entry.get("dat", "denen")).replace("{name}", cname),
				"poss": str(entry.get("poss", "deren")).replace("{name}", cname),
				"title": str(entry.get("title", "Capt.")),
			}
	return {"nom": "dey", "dat": "denen", "poss": "deren", "title": "Capt."}


func set_livery(livery_id: String) -> void:
	active_livery_id = livery_id
	EventBus.livery_changed.emit(livery_id)


func set_transponder(active: bool) -> void:
	transponder_active = active
	EventBus.transponder_toggled.emit(active)


func update_controls_config(key: String, value: Variant) -> void:
	controls_config[key] = value
	EventBus.controls_config_changed.emit(controls_config)
	save_settings()


func update_gfx_config(key: String, value: Variant) -> void:
	gfx_config[key] = value
	EventBus.gfx_config_changed.emit(gfx_config)
	save_settings()


## Wendet ein Fertig-Preset an (setzt auch den Preset-Tag für die UI-Hervorhebung).
## `persist=false` für QA-Flags (--qa-gfx), damit Test-Läufe die gespeicherten
## Spielereinstellungen nicht überschreiben.
func apply_gfx_preset(preset: String, persist: bool = true) -> void:
	if not GFX_PRESETS.has(preset):
		return
	var preset_cfg: Dictionary = GFX_PRESETS[preset]
	for k in preset_cfg:
		gfx_config[k] = preset_cfg[k]
	gfx_config["preset"] = preset
	EventBus.gfx_config_changed.emit(gfx_config)
	if persist:
		save_settings()


# ---------------------------------------------------------------------------
# Persistenz (Playtest: "Ich stelle die Steuerung immer beim Start neu ein")
# ---------------------------------------------------------------------------

const SETTINGS_PATH := "user://freeport_settings.json"


func _ready() -> void:
	load_settings()


## Lädt Controls- & GFX-Einstellungen (user://) — unbekannte Keys werden ignoriert.
func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if parsed is not Dictionary:
		return
	var src: Dictionary = parsed
	var cc: Variant = src.get("controls", {})
	if cc is Dictionary:
		for k in cc:
			if controls_config.has(k):
				controls_config[k] = (cc as Dictionary)[k]
	var gc: Variant = src.get("gfx", {})
	if gc is Dictionary:
		for k in gc:
			if gfx_config.has(k):
				gfx_config[k] = (gc as Dictionary)[k]
	EventBus.controls_config_changed.emit(controls_config)
	EventBus.gfx_config_changed.emit(gfx_config)


## Sichert beide Configs nach jeder Änderung (Datei ist winzig, Writes selten).
func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"controls": controls_config, "gfx": gfx_config}))
	f.close()
