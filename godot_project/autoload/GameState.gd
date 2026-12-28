extends Node
## Central persistent game state: Captain profile, Normal Career Start (small starter ship
## `sc_wren_1`, 1 starter crewmate, modest credits), owned ships & swappable MOD-sample
## engines, recruited/rescued crew roster, livery, controls & Retro-FX settings.

var credits: int = 1200
var wanted_stars: int = 0
var transponder_active: bool = false
var active_ship_id: String = "sc_wren_1"
var active_livery_id: String = "kestrel_polar"
var active_engine_id: String = "eng_stock_ion"
var owned_ships: Array[String] = ["sc_wren_1"]
var owned_engines: Array[String] = ["eng_stock_ion"]
var hired_crew: Array[Dictionary] = []
var rescued_crew_count: int = 0
var salvaged_locations: Array[String] = []
var completed_contracts: int = 0
var current_system_id: String = "kestrel_rand"
var visited_systems: Array[String] = ["kestrel_rand"]
var active_quests: Array[Dictionary] = []
var completed_quest_ids: Array[String] = []
var tutorial_dismissed: bool = false
var game_paused: bool = false

# True Fullscreen Display Mode ("windowed" | "borderless" | "exclusive_fullscreen")
var display_mode: String = "windowed"

# Multi-Chapter Main Story ("Das Kestrel-Vektor-Protokoll"), Factions & Lore Codex
var story_stage: int = 0
var story_choices: Dictionary = {}
var unlocked_lore: Array[String] = ["kestrel_rand", "cpc_customs", "freight_guild", "kobal_cartel", "kestrel_protocol"]
var faction_rep: Dictionary = {"cpc_customs": 0, "freight_guild": 10, "kobal_cartel": 0}
var teleporter_unlocked: bool = false

# Procedural Universe Seed, Unlocked Secret Sectors, Emergent Crew Hooks & Freeform Paint (v0.1.2)
var galaxy_seed: String = "KESTREL-CLASSIC"
var generated_galaxy: Array[Dictionary] = []
var unlocked_secret_systems: Array[String] = []
var crew_story_hooks: Array[Dictionary] = []
var custom_paint: Dictionary = {
	"enabled": false,
	"primary": "#DCE6F0",
	"secondary": "#2A3E59",
	"accent": "#22E3FF",
}
var pending_load_snapshot: Dictionary = {}
const SAVE_DIR := "user://saves"
const SAVE_SCHEMA_VERSION := 1

# Controls & Accessibility Settings (Keyboard/Mouse + Gamepad Controller)
var controls_config: Dictionary = {
	"flight_steering": "cursor_steer", # "cursor_steer" | "direct_rcs"
	"interior_wasd_mode": "captain_move", # "captain_move" | "camera_pan"
	"gamepad_enabled": true,
	"gamepad_deadzone": 0.22,
	"auto_align_interior_camera": true,
	"show_secret_overlay": true,
}

# Graphics & Retro-FX (80er/90er-Look).
# Regression-Fix: Default = CLEAN (kristallklare HD-Lesbarkeit!), und `world_only = true`
# schützt HUD-Text & Telemetrie auch dann, wenn der Spieler CRT/Amiga/Pixel90s aktiviert!
var gfx_config: Dictionary = {
	"preset": "clean",      # "clean" | "amiga" | "crt" | "pixel90s" | "custom"
	"pixel_downscale": 1,   # 1 = aus | 2..4 = Downscale-Faktor
	"scanlines": 0.0,       # 0..1 Stärke
	"color_steps": 0.0,     # 0 = aus | 5..10 Quantisierungsstufen pro Kanal
	"dither": 0.0,          # 0..1 geordnetes Bayer-4x4-Dithering
	"vignette": 0.0,        # 0..1
	"aberration": 0.0,      # chromatischer Versatz in px
	"curvature": 0.0,       # Ballungskrümmung
	"world_only": true,     # true = Retro-FX nur auf Spielwelt (HUD bleibt 100% scharf!)
}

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
		"pixel_downscale": 2, "scanlines": 0.35, "color_steps": 0.0,
		"dither": 0.0, "vignette": 0.25, "aberration": 0.5, "curvature": 0.015,
	},
	"pixel90s": {
		"pixel_downscale": 2, "scanlines": 0.18, "color_steps": 6.0,
		"dither": 0.35, "vignette": 0.15, "aberration": 0.0, "curvature": 0.0,
	},
}

# Default Captain Profile (clean athletic humanoid pilot, collapsible pronouns default "he")
var captain: Dictionary = {
	"name": "Corvus",
	"callsign": "WREN-01",
	"species_id": "human",
	"morphology_id": "arms_2",
	"body_type_id": "athletic_m",
	"pronoun_id": "he",
	"custom_pronouns": {"nom": "xier", "dat": "xiesem", "poss": "xieser", "title": "Capt."},
	"voice_id": "deep",
	"hairstyle_id": "standard",
	"hair_color_hex": "#6E4229",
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
		"piloting": 5,
		"engineering": 3,
		"physique": 3,
		"subterfuge": 3,
		"tactics": 1,
	},
	"installed_cyberware": [],
	"capacity_shards": 0,
}

const SETTINGS_PATH := "user://freeport_settings.json"
const SETTINGS_VERSION := 2


func _ready() -> void:
	_init_starter_crew()
	ensure_galaxy_generated()
	load_settings()
	if not DisplayServer.get_name().to_lower().contains("headless"):
		apply_display_mode(display_mode, false)


func ensure_galaxy_generated(force: bool = false) -> void:
	if force or generated_galaxy.is_empty():
		generated_galaxy = GalaxyGenerator.generate_galaxy(galaxy_seed)


func get_galaxy_systems() -> Array[Dictionary]:
	ensure_galaxy_generated()
	return generated_galaxy


func get_visible_galaxy_systems() -> Array[Dictionary]:
	ensure_galaxy_generated()
	var out: Array[Dictionary] = []
	for s in generated_galaxy:
		if not bool(s.get("hidden", false)) or (str(s.get("id", "")) in unlocked_secret_systems):
			out.append(s)
	return out


func get_system_by_id(sys_id: String) -> Dictionary:
	ensure_galaxy_generated()
	for s in generated_galaxy:
		if str(s.get("id", "")) == sys_id:
			return s
	return DataRegistry.get_by_id("star_systems", sys_id)


func unlock_secret_sector_from_rumor() -> Dictionary:
	ensure_galaxy_generated()
	var sec := DynamicQuestEngine.unlock_next_secret_sector(generated_galaxy, unlocked_secret_systems)
	if not sec.is_empty():
		EventBus.secret_sector_unlocked.emit(str(sec["id"]), str(sec["name"]))
	return sec


func register_rescued_crew_story(crew_def: Dictionary) -> Dictionary:
	ensure_galaxy_generated()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var hook := DynamicQuestEngine.create_crew_story_hook(crew_def, current_system_id, generated_galaxy, rng)
	crew_story_hooks.append(hook)
	return hook


func set_custom_paint(enabled: bool, primary_hex: String, secondary_hex: String, accent_hex: String) -> void:
	custom_paint = {
		"enabled": enabled,
		"primary": primary_hex,
		"secondary": secondary_hex,
		"accent": accent_hex,
	}
	EventBus.custom_paint_changed.emit(custom_paint)
	EventBus.livery_changed.emit(active_livery_id)


func get_effective_livery() -> Dictionary:
	var liv := DataRegistry.get_livery(active_livery_id).duplicate(true)
	if bool(custom_paint.get("enabled", false)):
		liv["hull_primary"] = str(custom_paint.get("primary", "#DCE6F0"))
		liv["hull_secondary"] = str(custom_paint.get("secondary", "#2A3E59"))
		liv["hull_stripe"] = str(custom_paint.get("accent", "#22E3FF"))
		liv["name"] = "Eigene Lackierung"
	return liv


## Full Save-File Persistence (`user://saves/<slot_id>.json`) for Save & Load!
func save_game(slot_id: String, world_snapshot: Dictionary = {}) -> Dictionary:
	var abs_dir := ProjectSettings.globalize_path(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var clean_slot := slot_id.strip_edges().to_lower()
	if clean_slot.is_empty():
		clean_slot = "quicksave"
	var path := "%s/%s.json" % [SAVE_DIR, clean_slot]
	var ts := Time.get_datetime_string_from_system(false, true)
	var sys := get_system_by_id(current_system_id)
	var payload := {
		"schema_version": SAVE_SCHEMA_VERSION,
		"slot_id": clean_slot,
		"saved_at": ts,
		"summary": "%s — %s | %d Cr | %s" % [
			str(captain.get("name", "Captain")),
			str(sys.get("name", current_system_id)),
			credits,
			active_ship_id,
		],
		"galaxy_seed": galaxy_seed,
		"unlocked_secret_systems": unlocked_secret_systems,
		"crew_story_hooks": crew_story_hooks,
		"captain": captain,
		"credits": credits,
		"wanted_stars": wanted_stars,
		"transponder_active": transponder_active,
		"active_ship_id": active_ship_id,
		"active_livery_id": active_livery_id,
		"custom_paint": custom_paint,
		"active_engine_id": active_engine_id,
		"owned_ships": owned_ships,
		"owned_engines": owned_engines,
		"hired_crew": hired_crew,
		"rescued_crew_count": rescued_crew_count,
		"salvaged_locations": salvaged_locations,
		"completed_contracts": completed_contracts,
		"current_system_id": current_system_id,
		"visited_systems": visited_systems,
		"active_quests": active_quests,
		"completed_quest_ids": completed_quest_ids,
		"tutorial_dismissed": tutorial_dismissed,
		"story_stage": story_stage,
		"story_choices": story_choices,
		"unlocked_lore": unlocked_lore,
		"faction_rep": faction_rep,
		"teleporter_unlocked": teleporter_unlocked,
		"world_snapshot": world_snapshot,
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "reason": "Konnte Speicherdatei nicht öffnen: " + path}
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	EventBus.game_saved.emit(clean_slot, path)
	return {"ok": true, "path": path, "summary": str(payload["summary"]), "saved_at": ts}


func load_game(slot_id: String) -> Dictionary:
	var clean_slot := slot_id.strip_edges().to_lower()
	var path := "%s/%s.json" % [SAVE_DIR, clean_slot]
	if not FileAccess.file_exists(path):
		return {"ok": false, "reason": "Kein Spielstand in Slot '%s' vorhanden." % clean_slot}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return {"ok": false, "reason": "Spielstand-Datei beschädigt."}
	var d: Dictionary = parsed
	galaxy_seed = str(d.get("galaxy_seed", "KESTREL-CLASSIC"))
	ensure_galaxy_generated(true)
	unlocked_secret_systems.clear()
	for s_id in d.get("unlocked_secret_systems", []):
		unlocked_secret_systems.append(str(s_id))
	crew_story_hooks.clear()
	for hk in d.get("crew_story_hooks", []):
		if hk is Dictionary:
			crew_story_hooks.append((hk as Dictionary).duplicate(true))
	if d.get("captain") is Dictionary:
		captain = (d["captain"] as Dictionary).duplicate(true)
	credits = int(d.get("credits", 1200))
	wanted_stars = int(d.get("wanted_stars", 0))
	transponder_active = bool(d.get("transponder_active", false))
	active_ship_id = str(d.get("active_ship_id", "sc_wren_1"))
	active_livery_id = str(d.get("active_livery_id", "kestrel_polar"))
	if d.get("custom_paint") is Dictionary:
		custom_paint = (d["custom_paint"] as Dictionary).duplicate(true)
	active_engine_id = str(d.get("active_engine_id", "eng_stock_ion"))
	owned_ships.clear()
	for os_id in d.get("owned_ships", ["sc_wren_1"]):
		owned_ships.append(str(os_id))
	owned_engines.clear()
	for oe_id in d.get("owned_engines", ["eng_stock_ion"]):
		owned_engines.append(str(oe_id))
	hired_crew.clear()
	for hc in d.get("hired_crew", []):
		if hc is Dictionary:
			hired_crew.append((hc as Dictionary).duplicate(true))
	rescued_crew_count = int(d.get("rescued_crew_count", 0))
	salvaged_locations.clear()
	for sl in d.get("salvaged_locations", []):
		salvaged_locations.append(str(sl))
	completed_contracts = int(d.get("completed_contracts", 0))
	current_system_id = str(d.get("current_system_id", "kestrel_rand"))
	visited_systems.clear()
	for vs in d.get("visited_systems", ["kestrel_rand"]):
		visited_systems.append(str(vs))
	active_quests.clear()
	for aq in d.get("active_quests", []):
		if aq is Dictionary:
			active_quests.append((aq as Dictionary).duplicate(true))
	completed_quest_ids.clear()
	for cq in d.get("completed_quest_ids", []):
		completed_quest_ids.append(str(cq))
	tutorial_dismissed = bool(d.get("tutorial_dismissed", false))
	story_stage = int(d.get("story_stage", 0))
	if d.get("story_choices") is Dictionary:
		story_choices = (d["story_choices"] as Dictionary).duplicate(true)
	unlocked_lore.clear()
	for ul in d.get("unlocked_lore", []):
		unlocked_lore.append(str(ul))
	if d.get("faction_rep") is Dictionary:
		faction_rep = (d["faction_rep"] as Dictionary).duplicate(true)
	teleporter_unlocked = bool(d.get("teleporter_unlocked", false))
	pending_load_snapshot = (d.get("world_snapshot", {}) as Dictionary).duplicate(true) if d.get("world_snapshot") is Dictionary else {}
	EventBus.game_loaded.emit(clean_slot)
	return {"ok": true, "slot_id": clean_slot, "summary": str(d.get("summary", clean_slot))}


func list_save_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sid in ["quicksave", "slot_1", "slot_2", "slot_3"]:
		var path := "%s/%s.json" % [SAVE_DIR, sid]
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				var d: Dictionary = parsed
				out.append({
					"slot_id": sid,
					"exists": true,
					"saved_at": str(d.get("saved_at", "")),
					"summary": str(d.get("summary", sid)),
					"seed": str(d.get("galaxy_seed", "")),
				})
				continue
		out.append({"slot_id": sid, "exists": false, "saved_at": "", "summary": "(Leer)", "seed": ""})
	return out


func has_any_save() -> bool:
	for s in list_save_slots():
		if bool(s.get("exists", false)):
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			toggle_fullscreen()
			get_viewport().set_input_as_handled()


## Switches between Windowed, Borderless Fullscreen, and True Exclusive Fullscreen (hides Windows taskbar!).
func apply_display_mode(mode_id: String, persist: bool = true) -> void:
	if mode_id not in ["windowed", "borderless", "exclusive_fullscreen"]:
		mode_id = "windowed"
	display_mode = mode_id
	if not DisplayServer.get_name().to_lower().contains("headless"):
		match mode_id:
			"exclusive_fullscreen":
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			"borderless":
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
				var scr := DisplayServer.window_get_current_screen()
				DisplayServer.window_set_position(DisplayServer.screen_get_position(scr))
				DisplayServer.window_set_size(DisplayServer.screen_get_size(scr))
			_:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
				DisplayServer.window_set_size(Vector2i(1280, 720))
				var scr2 := DisplayServer.window_get_current_screen()
				var s_pos := DisplayServer.screen_get_position(scr2)
				var s_sz := DisplayServer.screen_get_size(scr2)
				DisplayServer.window_set_position(s_pos + (s_sz - Vector2i(1280, 720)) / 2)
	EventBus.display_mode_changed.emit(display_mode)
	if persist:
		save_settings()


func toggle_fullscreen() -> String:
	var nxt := "windowed" if display_mode in ["exclusive_fullscreen", "borderless"] else "exclusive_fullscreen"
	apply_display_mode(nxt, true)
	return nxt


func cycle_display_mode() -> String:
	var order := ["windowed", "borderless", "exclusive_fullscreen"]
	var idx := order.find(display_mode)
	var nxt: String = order[(idx + 1) % order.size()]
	apply_display_mode(nxt, true)
	return nxt


func advance_story(next_stage: int, choice_key: String = "", choice_val: String = "") -> void:
	if next_stage > story_stage:
		story_stage = next_stage
	if not choice_key.is_empty():
		story_choices[choice_key] = choice_val
	var ch := DataRegistry.get_by_id("story_lore", "chapter_%d" % story_stage)
	var title := str(ch.get("title", "Kapitel %d" % story_stage))
	EventBus.story_progressed.emit(story_stage, title)


func unlock_lore(lore_id: String) -> void:
	if not lore_id.is_empty() and not (lore_id in unlocked_lore):
		unlocked_lore.append(lore_id)


func add_faction_rep(fac_id: String, delta_rep: int) -> void:
	faction_rep[fac_id] = clampi(int(faction_rep.get(fac_id, 0)) + delta_rep, -100, 100)


func _init_starter_crew() -> void:
	if not hired_crew.is_empty():
		return
	# Normal Game Start: 1 loyal starter crewmate (Co-Pilotin & Bordingenieurin!)
	hired_crew = [
		{
			"id": "crew_starter_01",
			"name": "Kira (Co-Pilotin)",
			"role_title": "Co-Pilotin & Mechanikerin",
			"programs": ["PILOT", "REPAIR"],
			"squad_group": 1,
			"hire_cost": 0,
			"origin": "Start-Crew",
			"profile": {
				"name": "Kira",
				"role": "crew",
				"species_id": "human",
				"morphology_id": "arms_2",
				"body_type_id": "athletic_f",
				"hairstyle_id": "standard",
				"hair_color_hex": "#B84A2D",
				"skin_hex": "#F4D4BC",
				"outfit_primary_hex": "#DCE6F0",
				"outfit_trim_hex": "#22E3FF",
				"face_id": "sharp_smirk",
				"wusel_key": "athletic_f",
			},
		}
	]


## Resets career progression cleanly when starting a fresh game from CharGen!
func start_new_career() -> void:
	credits = 1200
	wanted_stars = 0
	transponder_active = false
	active_ship_id = "sc_wren_1"
	active_livery_id = "kestrel_polar"
	active_engine_id = "eng_stock_ion"
	owned_ships = ["sc_wren_1"]
	owned_engines = ["eng_stock_ion"]
	rescued_crew_count = 0
	salvaged_locations.clear()
	completed_contracts = 0
	current_system_id = "kestrel_rand"
	visited_systems = ["kestrel_rand"]
	active_quests.clear()
	completed_quest_ids.clear()
	tutorial_dismissed = false
	story_stage = 0
	story_choices.clear()
	unlocked_lore = ["kestrel_rand", "cpc_customs", "freight_guild", "kobal_cartel", "kestrel_protocol"]
	faction_rep = {"cpc_customs": 0, "freight_guild": 10, "kobal_cartel": 0}
	teleporter_unlocked = false
	unlocked_secret_systems.clear()
	crew_story_hooks.clear()
	custom_paint = {"enabled": false, "primary": "#DCE6F0", "secondary": "#2A3E59", "accent": "#22E3FF"}
	pending_load_snapshot = {}
	ensure_galaxy_generated(true)
	hired_crew.clear()
	_init_starter_crew()
	EventBus.engine_changed.emit(active_engine_id)


func set_captain_profile(profile: Dictionary) -> void:
	captain = profile.duplicate(true)
	EventBus.captain_created.emit(captain)


func get_active_engine() -> Dictionary:
	var ed := DataRegistry.get_by_id("engines", active_engine_id)
	if ed.is_empty():
		var all_e := DataRegistry.get_list("engines")
		return all_e[0] if not all_e.is_empty() else {}
	return ed


func buy_or_equip_engine(engine_id: String) -> Dictionary:
	var ed := DataRegistry.get_by_id("engines", engine_id)
	if ed.is_empty():
		return {"ok": false, "reason": "Unbekanntes Triebwerk."}
	if engine_id in owned_engines:
		active_engine_id = engine_id
		EventBus.engine_changed.emit(engine_id)
		return {"ok": true, "reason": "Triebwerk gewechselt: %s!" % str(ed["name"])}
	var cost := int(ed.get("cost_credits", 1000))
	if credits < cost:
		return {"ok": false, "reason": "Nicht genug Credits (%d Cr benötigt)!" % cost}
	credits -= cost
	owned_engines.append(engine_id)
	active_engine_id = engine_id
	EventBus.engine_changed.emit(engine_id)
	return {"ok": true, "reason": "%s gekauft & installiert (-%d Cr)!" % [str(ed["name"]), cost]}


func buy_or_select_ship(ship_id: String) -> Dictionary:
	var sdef := DataRegistry.get_by_id("ships", ship_id)
	if sdef.is_empty():
		return {"ok": false, "reason": "Unbekanntes Schiff."}
	if ship_id in owned_ships:
		active_ship_id = ship_id
		return {"ok": true, "reason": "Schiff aus dem Hangar geholt: %s." % str(sdef["name"])}
	var cost := int(sdef.get("price_credits", 12000))
	if credits < cost:
		return {"ok": false, "reason": "Nicht genug Credits für %s (%d Cr benötigt)!" % [str(sdef["name"]), cost]}
	credits -= cost
	owned_ships.append(ship_id)
	active_ship_id = ship_id
	return {"ok": true, "reason": "Neues Schiff gekauft: %s (-%d Cr)!" % [str(sdef["name"]), cost]}


func add_hired_crew(crew_def: Dictionary) -> void:
	hired_crew.append(crew_def.duplicate(true))
	EventBus.crew_recruited.emit(crew_def)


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
	var cname := str(profile.get("name", "Corvus"))
	var pid := str(profile.get("pronoun_id", "he"))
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
				"nom": str(entry.get("nom", "er")).replace("{name}", cname),
				"dat": str(entry.get("dat", "ihm")).replace("{name}", cname),
				"poss": str(entry.get("poss", "sein")).replace("{name}", cname),
				"title": str(entry.get("title", "Capt.")),
			}
	return {"nom": "er", "dat": "ihm", "poss": "sein", "title": "Capt."}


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
	# Only restore gfx settings saved with SETTINGS_VERSION >= 2 so obsolete v0.0.1.3
	# forced CRT-over-UI files cleanly migrate to crisp HD default!
	if int(src.get("version", 1)) >= SETTINGS_VERSION:
		var gc: Variant = src.get("gfx", {})
		if gc is Dictionary:
			for k in gc:
				if gfx_config.has(k):
					gfx_config[k] = (gc as Dictionary)[k]
		if src.has("display_mode"):
			var dm := str(src["display_mode"])
			if dm in ["windowed", "borderless", "exclusive_fullscreen"]:
				display_mode = dm
	EventBus.controls_config_changed.emit(controls_config)
	EventBus.gfx_config_changed.emit(gfx_config)


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"version": SETTINGS_VERSION, "display_mode": display_mode, "controls": controls_config, "gfx": gfx_config}))
	f.close()
