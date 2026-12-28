class_name NpcGenerator
extends RefCounted
## Procedural generator for charming, visually distinct NPCs (hireable crew, rescued
## survivors, passengers, fixers) including Bodyshape A/B/C/D, Synths, Keth, Silt,
## AND our 3 quirky alien species with visibly different statures (0.68x Vrix Tiny Tinkerer,
## 1.34x Goliath Gentle-Giant Loader, and Solari Triple-Optic Holo-Navigator!).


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
	if sp_id == "vrix_tinkerer":
		body_id = "tiny_tinkerer"
	elif sp_id == "goliath_bulwark":
		body_id = "giant_loader"
	elif sp_id == "solari_optic":
		body_id = "holo_mystic"
	elif sp_id == "autonomous_robot":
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
	elif rng.randf() < 0.12 and sp_id not in ["vrix_tinkerer", "goliath_bulwark"]:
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


## Generates a signature quirky alien specialist (Tiny Tinkerer, Giant Loader, or Holo-Navigator)!
static func generate_quirky_specialist(rng: RandomNumberGenerator, archetype: String, origin: String = "Station", free_rescue: bool = false) -> Dictionary:
	match archetype:
		"tiny_tinkerer":
			var nm: String = str(["Pip-Nik 'Funken'", "Trixi 'Schraube'", "Zik-Zak 'Volt'"][rng.randi() % 3])
			return {
				"id": "crew_vrix_%d" % (rng.randi() % 9999),
				"name": "%s (Mini-Tüftler)" % nm,
				"role_title": "Vrix-Reaktor-Tüftler (0.68x)",
				"programs": ["REPAIR", "SABOTAGE"],
				"preferred_station": "REACTOR",
				"squad_group": 2,
				"hire_cost": 0 if free_rescue else 720,
				"origin": origin,
				"bio": "Winzig, überdreht & genial: +65% Schweiß-/Reparaturtempo, übertaktet Reaktoren!",
				"profile": {
					"name": nm,
					"role": "crew",
					"species_id": "vrix_tinkerer",
					"morphology_id": "arms_2",
					"body_type_id": "tiny_tinkerer",
					"hairstyle_id": "standard",
					"hair_color_hex": "#2A3446",
					"skin_hex": "#7E93AD",
					"outfit_trim_hex": "#22E3FF",
					"face_id": "sharp_smirk",
					"wusel_key": "tiny_tinkerer",
				},
			}
		"giant_loader":
			var nm2: String = str(["Bram-9 'Koloss'", "Gorg 'Anker'", "Tork 'Stahlarm'"][rng.randi() % 3])
			return {
				"id": "crew_goliath_%d" % (rng.randi() % 9999),
				"name": "%s (Schwerlaster)" % nm2,
				"role_title": "Koloss-Enter- & Frachtriese (1.34x)",
				"programs": ["SECURITY", "LOGISTICS"],
				"preferred_station": "AIRLOCK",
				"squad_group": 1,
				"hire_cost": 0 if free_rescue else 840,
				"origin": origin,
				"bio": "Sanftmütiger Riese im Exo-Kragen: doppelte Tragkraft, +60 HP beim Entern!",
				"profile": {
					"name": nm2,
					"role": "crew",
					"species_id": "goliath_bulwark",
					"morphology_id": "arms_2",
					"body_type_id": "giant_loader",
					"hairstyle_id": "standard",
					"hair_color_hex": "#6C98A8",
					"skin_hex": "#6C98A8",
					"outfit_trim_hex": "#F2B134",
					"face_id": "sharp_smirk",
					"wusel_key": "giant_loader",
				},
			}
		_:
			var nm3: String = str(["Vela-7 'Oktav'", "Sira 'Prisma'", "Lyris 'Vektor'"][rng.randi() % 3])
			return {
				"id": "crew_solari_%d" % (rng.randi() % 9999),
				"name": "%s (Holo-Navigator)" % nm3,
				"role_title": "Solari Dreifach-Optik-Navigator",
				"programs": ["PILOT", "PROTOCOL"],
				"preferred_station": "SENSORS",
				"squad_group": 1,
				"hire_cost": 0 if free_rescue else 880,
				"origin": origin,
				"bio": "Dreifach-Optik-Sensorik: +30% Sensorreichweite & präzises Taktik-Beamen!",
				"profile": {
					"name": nm3,
					"role": "crew",
					"species_id": "solari_optic",
					"morphology_id": "arms_2",
					"body_type_id": "holo_mystic",
					"hairstyle_id": "standard",
					"hair_color_hex": "#B8A6E6",
					"skin_hex": "#E8DEF6",
					"outfit_trim_hex": "#FF3E8A",
					"face_id": "sharp_smirk",
					"wusel_key": "holo_mystic",
				},
			}


## Generates a complete hireable or rescueable crew specialist card!
static func generate_crew_candidate(rng: RandomNumberGenerator, origin: String = "Station", free_rescue: bool = false) -> Dictionary:
	# 42% chance to roll one of our memorable quirky alien species directly!
	if rng.randf() < 0.42:
		var pick: String = str(["tiny_tinkerer", "giant_loader", "holo_mystic"][rng.randi() % 3])
		return generate_quirky_specialist(rng, pick, origin, free_rescue)
	var prof := generate_random_profile(rng, "crew")
	var specialties := [
		{"title": "Bordingenieur", "programs": ["REPAIR", "LOGISTICS"], "station": "REACTOR", "cost": 650, "group": 2, "bio": "Hält Reaktor & Hülle mit ruhiger Hand zusammen."},
		{"title": "Co-Pilot / Navigator", "programs": ["PILOT", "PROTOCOL"], "station": "HELM", "cost": 800, "group": 1, "bio": "Spezialist für knappe Dock-Anflüge & Kalt-Kurs."},
		{"title": "Fracht-Spezialist", "programs": ["LOGISTICS", "REPAIR"], "station": "NONE", "cost": 550, "group": 2, "bio": "Schleppt schwere Kisten und findet jedes Versteck."},
		{"title": "Bord-Sicherheit", "programs": ["SECURITY", "PROTOCOL"], "station": "AIRLOCK", "cost": 900, "group": 1, "bio": "Sorgt bei Enter-Versuchen & unruhigen Gästen für Ruhe."},
		{"title": "Sensor-Taktiker", "programs": ["PILOT", "REPAIR"], "station": "SENSORS", "cost": 780, "group": 3, "bio": "Kalibriert Langstrecken-Sensoren & Funk-Bluffs."},
	]
	var spec: Dictionary = specialties[rng.randi() % specialties.size()]
	var cname := str(prof["name"])
	return {
		"id": "crew_%s_%d" % [cname.to_lower(), rng.randi() % 9999],
		"name": "%s (%s)" % [cname, str(spec["title"]).split(" ")[0]],
		"role_title": str(spec["title"]),
		"programs": spec["programs"],
		"preferred_station": str(spec["station"]),
		"squad_group": int(spec["group"]),
		"hire_cost": 0 if free_rescue else int(spec["cost"]),
		"origin": origin,
		"bio": str(spec["bio"]),
		"profile": prof,
	}
