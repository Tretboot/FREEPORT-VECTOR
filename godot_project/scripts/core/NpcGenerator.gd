class_name NpcGenerator
extends RefCounted
## Procedural generator for charming, visually distinct NPCs (hireable crew, rescued
## survivors, passengers, fixers) using our cohesive Bodyshape A/B/C/D & alien portraits
## so portraits and top-down Wusel sprites are always 100% synchronized.


static func generate_random_profile(rng: RandomNumberGenerator, role: String = "crew") -> Dictionary:
	var species_list := DataRegistry.get_list("species")
	var presets := DataRegistry.get_catalog("appearance_presets")
	var names: Array = presets.get("random_npc_names", ["Corvus", "Elena", "Nova", "Vex", "Kira"])
	var pronouns: Array = presets.get("pronouns", [])
	var voices: Array = presets.get("voices", [])
	var hair_colors: Array = presets.get("hair_colors", [])
	var faces: Array = presets.get("face_presets", [])
	var outfits: Array = presets.get("outfit_colors", [])

	var sp: Dictionary = species_list[rng.randi() % maxi(1, species_list.size())]
	var sp_id := str(sp.get("id", "human"))
	var skins: Array = sp.get("skin_palette", ["#F4D4BC"])
	var skin_hex := str(skins[rng.randi() % maxi(1, skins.size())])

	var body_id := "athletic_m"
	if sp_id == "autonomous_robot":
		body_id = "synth_shell" if rng.randf() < 0.78 else "industrial_bot"
	elif sp_id == "keth_hauler":
		body_id = "heavy_alien"
	elif sp_id == "silt_chameleon":
		body_id = "silt_noir"
	else:
		var organic_bodies := ["athletic_m", "athletic_f", "androgynous", "corpulent"]
		body_id = organic_bodies[rng.randi() % organic_bodies.size()]

	var morph_id := "arms_2"
	if sp_id == "keth_hauler":
		morph_id = "arms_4" if rng.randf() < 0.75 else "arms_3"
	elif rng.randf() < 0.12:
		morph_id = "arms_3"

	var hc: Dictionary = hair_colors[rng.randi() % maxi(1, hair_colors.size())]
	var fc: Dictionary = faces[rng.randi() % maxi(1, faces.size())]
	var ot: Dictionary = outfits[rng.randi() % maxi(1, outfits.size())]
	var pr: Dictionary = pronouns[rng.randi() % maxi(1, mini(3, pronouns.size()))]
	var vc: Dictionary = voices[rng.randi() % maxi(1, voices.size())]

	return {
		"name": str(names[rng.randi() % maxi(1, names.size())]),
		"role": role,
		"species_id": sp_id,
		"morphology_id": morph_id,
		"body_type_id": body_id,
		"pronoun_id": str(pr.get("id", "he")),
		"voice_id": str(vc.get("id", "neutral")),
		"hairstyle_id": "standard",
		"hair_color_hex": str(hc.get("hex", "#6E4229")),
		"facial_hair_id": "none",
		"face_id": str(fc.get("id", "sharp_smirk")),
		"skin_hex": skin_hex,
		"outfit_primary_hex": str(ot.get("primary", "#DCE6F0")),
		"outfit_trim_hex": str(ot.get("trim", "#22E3FF")),
	}


## Generates a complete hireable or rescueable crew specialist card!
static func generate_crew_candidate(rng: RandomNumberGenerator, origin: String = "Station", free_rescue: bool = false) -> Dictionary:
	var prof := generate_random_profile(rng, "crew")
	var specialties := [
		{"title": "Bordingenieur", "programs": ["REPAIR", "LOGISTICS"], "cost": 650, "group": 2, "bio": "Hält Reaktor & Hülle mit ruhiger Hand zusammen."},
		{"title": "Co-Pilot / Navigator", "programs": ["PILOT", "PROTOCOL"], "cost": 800, "group": 1, "bio": "Spezialist für knappe Dock-Anflüge & Kalt-Kurs."},
		{"title": "Fracht-Spezialist", "programs": ["LOGISTICS", "REPAIR"], "cost": 550, "group": 2, "bio": "Schleppt schwere Kisten und findet jedes Versteck."},
		{"title": "Bord-Sicherheit", "programs": ["SECURITY", "PROTOCOL"], "cost": 900, "group": 1, "bio": "Sorgt bei Enter-Versuchen & unruhigen Gästen für Ruhe."},
		{"title": "Bord-Sanitäter", "programs": ["MEDIC", "SERVICE"], "cost": 750, "group": 3, "bio": "Flickt verletzte Crew — keine Bot-Fehlbesetzungen mehr!"},
	]
	var spec: Dictionary = specialties[rng.randi() % specialties.size()]
	var cname := str(prof["name"])
	return {
		"id": "crew_%s_%d" % [cname.to_lower(), rng.randi() % 9999],
		"name": "%s (%s)" % [cname, str(spec["title"]).split(" ")[0]],
		"role_title": str(spec["title"]),
		"programs": spec["programs"],
		"squad_group": int(spec["group"]),
		"hire_cost": 0 if free_rescue else int(spec["cost"]),
		"origin": origin,
		"bio": str(spec["bio"]),
		"profile": prof,
	}
