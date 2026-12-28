extends Node
## Data-driven & moddable JSON catalog registry.
## Loads base catalogs from `res://data/*.json`, then overlays any mods in
## `user://mods/<mod_name>/data/*.json` (patch by `id` or append new entries)
## with fault tolerance so broken mods log warnings without crashing the game.

const BASE_DATA_DIR := "res://data"
const MODS_ROOT_DIR := "user://mods"

const CATALOG_FILES := [
	"palette_clean",
	"species",
	"morphology",
	"skills",
	"cyberware",
	"appearance_presets",
	"items",
	"bots",
	"bot_mishaps",
	"ships",
	"ship_modules",
	"engines",
	"passengers",
	"interactables",
	"locations",
	"factions",
	"star_systems",
	"boarding_layouts",
	"npc_encounters",
	"story_lore",
]

var _catalogs: Dictionary = {}
var _indexed: Dictionary = {}
var loaded_mods: Array[String] = []
var load_warnings: Array[String] = []


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	_catalogs.clear()
	_indexed.clear()
	loaded_mods.clear()
	load_warnings.clear()

	for key in CATALOG_FILES:
		var base_path := "%s/%s.json" % [BASE_DATA_DIR, key]
		var data := _read_json_dict(base_path)
		if data.is_empty():
			load_warnings.append("Missing or invalid base catalog: " + base_path)
			continue
		_catalogs[key] = data

	_apply_mod_overrides()
	_rebuild_indices()
	print("[DataRegistry] Loaded %d catalogs, %d mods, %d warnings." % [
		_catalogs.size(), loaded_mods.size(), load_warnings.size()
	])


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("[DataRegistry] Invalid JSON dictionary in: " + path)
		return {}
	return parsed


func _apply_mod_overrides() -> void:
	var dir := DirAccess.open(MODS_ROOT_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var mod_name := dir.get_next()
	while not mod_name.is_empty():
		if dir.current_is_dir() and not mod_name.begins_with("."):
			var mod_data_dir := "%s/%s/data" % [MODS_ROOT_DIR, mod_name]
			if DirAccess.dir_exists_absolute(mod_data_dir):
				loaded_mods.append(mod_name)
				for key in CATALOG_FILES:
					var mod_file := "%s/%s.json" % [mod_data_dir, key]
					if FileAccess.file_exists(mod_file):
						var patch := _read_json_dict(mod_file)
						if patch.is_empty():
							load_warnings.append("Skipped invalid mod file: " + mod_file)
						else:
							_merge_catalog(key, patch)
		mod_name = dir.get_next()
	dir.list_dir_end()


func _merge_catalog(key: String, patch: Dictionary) -> void:
	if not _catalogs.has(key):
		_catalogs[key] = patch
		return
	var base: Dictionary = _catalogs[key]
	for k in patch.keys():
		if k == "items" and typeof(patch[k]) == TYPE_ARRAY and typeof(base.get("items")) == TYPE_ARRAY:
			base["items"] = _merge_id_array(base["items"], patch["items"])
		elif typeof(patch[k]) == TYPE_DICTIONARY and typeof(base.get(k)) == TYPE_DICTIONARY:
			var merged: Dictionary = base[k].duplicate(true)
			for sub_k in patch[k].keys():
				merged[sub_k] = patch[k][sub_k]
			base[k] = merged
		else:
			base[k] = patch[k]


func _merge_id_array(base_arr: Array, patch_arr: Array) -> Array:
	var result: Array = base_arr.duplicate(true)
	var pos_by_id: Dictionary = {}
	for i in range(result.size()):
		if typeof(result[i]) == TYPE_DICTIONARY and result[i].has("id"):
			pos_by_id[str(result[i]["id"])] = i
	for entry in patch_arr:
		if typeof(entry) != TYPE_DICTIONARY or not entry.has("id"):
			load_warnings.append("Mod entry skipped (missing 'id' field)")
			continue
		var eid := str(entry["id"])
		if pos_by_id.has(eid):
			var idx: int = pos_by_id[eid]
			var merged: Dictionary = result[idx].duplicate(true)
			for k in entry.keys():
				merged[k] = entry[k]
			result[idx] = merged
		else:
			pos_by_id[eid] = result.size()
			result.append(entry)
	return result


func _rebuild_indices() -> void:
	for key in _catalogs.keys():
		var cat: Dictionary = _catalogs[key]
		if cat.has("items") and typeof(cat["items"]) == TYPE_ARRAY:
			var map: Dictionary = {}
			for entry in cat["items"]:
				if typeof(entry) == TYPE_DICTIONARY and entry.has("id"):
					map[str(entry["id"])] = entry
			_indexed[key] = map


func get_catalog(key: String) -> Dictionary:
	return _catalogs.get(key, {})


func get_list(key: String, array_field: String = "items") -> Array:
	var cat: Dictionary = _catalogs.get(key, {})
	var arr: Variant = cat.get(array_field, [])
	return arr if typeof(arr) == TYPE_ARRAY else []


func get_by_id(key: String, id: String) -> Dictionary:
	var map: Dictionary = _indexed.get(key, {})
	return map.get(id, {})


func get_color(name: String, fallback: Color = Color.MAGENTA) -> Color:
	var colors: Dictionary = get_catalog("palette_clean").get("colors", {})
	if colors.has(name):
		return Color(str(colors[name]))
	return fallback


func get_livery(livery_id: String) -> Dictionary:
	for liv in get_list("palette_clean", "liveries"):
		if str(liv.get("id", "")) == livery_id:
			return liv
	var all_liv := get_list("palette_clean", "liveries")
	return all_liv[0] if not all_liv.is_empty() else {}
