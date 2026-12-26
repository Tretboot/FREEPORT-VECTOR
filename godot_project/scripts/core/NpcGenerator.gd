class_name NpcGenerator
extends RefCounted
## Procedural generator for charming, visually distinct NPCs (crew, passengers,
## fixers, pirates) using the exact same modular appearance tokens as CharGen
## so portraits and 4-layer top-down Wusel sprites are always 100% synchronized.


static func generate_random_profile(rng: RandomNumberGenerator, role: String = "crew") -> Dictionary:
	var species_list := DataRegistry.get_list("species")
	var presets := DataRegistry.get_catalog("appearance_presets")
	var names: Array = presets.get("random_npc_names", ["Nova", "Vex", "Kira"])
	var body_types: Array = presets.get("body_types", [])
	var pronouns: Array = presets.get("pronouns", [])
	var voices: Array = presets.get("voices", [])
	var hairstyles: Array = presets.get("hairstyles", [])
	var hair_colors: Array = presets.get("hair_colors", [])
	var faces: Array = presets.get("face_presets", [])
	var outfits: Array = presets.get("outfit_colors", [])

	var sp: Dictionary = species_list[rng.randi() % maxi(1, species_list.size())]
	var sp_id := str(sp.get("id", "human"))
	var skins: Array = sp.get("skin_palette", ["#F4D4BC"])
	var skin_hex := str(skins[rng.randi() % maxi(1, skins.size())])

	var body_id := "androgynous"
	if sp_id == "autonomous_robot":
		body_id = "synth_shell" if rng.randf() < 0.7 else "industrial_bot"
	elif sp_id == "keth_hauler":
		body_id = "heavy_alien"
	elif not body_types.is_empty():
		var organic_bodies := ["androgynous", "type_a", "type_b"]
		body_id = organic_bodies[rng.randi() % organic_bodies.size()]

	var morph_id := "arms_2"
	if sp_id == "keth_hauler":
		morph_id = "arms_4" if rng.randf() < 0.75 else "arms_3"
	elif rng.randf() < 0.15:
		morph_id = "arms_3"

	var hc: Dictionary = hair_colors[rng.randi() % maxi(1, hair_colors.size())]
	var hs: Dictionary = hairstyles[rng.randi() % maxi(1, hairstyles.size())]
	var fc: Dictionary = faces[rng.randi() % maxi(1, faces.size())]
	var ot: Dictionary = outfits[rng.randi() % maxi(1, outfits.size())]
	var pr: Dictionary = pronouns[rng.randi() % maxi(1, mini(4, pronouns.size()))]
	var vc: Dictionary = voices[rng.randi() % maxi(1, voices.size())]

	return {
		"name": str(names[rng.randi() % maxi(1, names.size())]),
		"role": role,
		"species_id": sp_id,
		"morphology_id": morph_id,
		"body_type_id": body_id,
		"pronoun_id": str(pr.get("id", "they")),
		"voice_id": str(vc.get("id", "neutral")),
		"hairstyle_id": str(hs.get("id", "tousled_anime")),
		"hair_color_hex": str(hc.get("hex", "#38C6FF")),
		"face_id": str(fc.get("id", "sharp_smirk")),
		"skin_hex": skin_hex,
		"outfit_primary_hex": str(ot.get("primary", "#DCE6F0")),
		"outfit_trim_hex": str(ot.get("trim", "#22E3FF")),
	}
