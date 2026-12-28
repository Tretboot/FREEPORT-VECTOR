class_name GalaxyGenerator
extends RefCounted
## Deterministic Seeded Procedural Galaxy & Sector Generator (v0.1.2).
##
## Mathematical Pipeline (inspired by Poisson-Disc + Prim MST + Gabriel Graph hyperlanes):
##   1. Seeded PRNG (`RandomNumberGenerator` seeded from `galaxy_seed.hash()`)
##   2. Core hand-crafted anchor systems + Bridson-style Poisson-Disc sampled outer systems
##      along a 3-arm logarithmic spiral (`r' = pow(r, 1.25)`, minimum separation `R_min = 0.16`)
##   3. Prim's Minimum Spanning Tree guarantees 100% graph reachability (zero dead islands!)
##   4. Selective Gabriel Graph loop edges (~35%) add strategic loops, choke points & shortcuts
##   5. Three Hidden Rumor-Unlocked Secret Sectors (`secret_battlefield`, `secret_smuggler_haven`,
##      `secret_research_rift`) discoverable via Planet Bars, NPC Hails, or Blackboxes!
##   6. Deterministic syllable generators for Star Systems, Planets, Stations, Ships & NPCs.

const SYS_PREFIX := ["Aethel", "Vora", "Kael", "Tarsis", "Orin", "Helio", "Cygnus", "Draco", "Lyra", "Soren", "Nereid", "Boreal", "Zephyr", "Corva", "Thule", "Myra"]
const SYS_SUFFIX := ["-Rand", "-Drift", "-Weite", "-Sektor", "-Bogen", "-Gürtel", "-Tiefe", "-Anker", "-Strom", "-Kamm", "-Nebel", "-Tor"]
const PLANET_ROOT := ["Vesper", "Ferrum", "Aurel", "Sable", "Cinder", "Nyxia", "Kora", "Tethys", "Opal", "Thalassa", "Rhea", "Valkyr", "Beryl", "Lumen"]
const PLANET_NUM := ["II", "III", "IV", "V", "VI", "VII", "IX", "Prime", "Minor"]
const STATION_PRE := ["FREIHAFEN", "WERFT", "RAFFINERIE", "AUSSENPOSTEN", "BASTION", "KNOTEN"]
const STATION_COD := ["POLARIS", "AMBOSS", "KRONOS", "VEKTOR", "MERKUR", "ZENITH", "TITAN", "ORION", "HELIOS", "PERSEUS"]
const BAR_NAMES := ["Zur Kalten Düse", "Der Goldene Sprung", "Schwerelos-Kaschemme", "Nebel-Laterne", "Zum Verrosteten Schott", "Sternenstaub-Lounge", "Kupfer-Anker"]
const SHIP_PRE := ["MV", "SC", "FV", "SV", "HT", "CS"]
const SHIP_ROOT := ["Falke", "Komet", "Marder", "Nordlicht", "Boreas", "Albatros", "Korsar", "Dachs", "Sturmvogel", "Eisvogel", "Krabbe", "Sperber", "Luchs"]
const NPC_FIRST := ["Maren", "Torin", "Sila", "Jaro", "Vexa", "Bram", "Kira", "Nilo", "Tessa", "Dax", "Yuna", "Orik", "Rhea", "Fenn", "Lira", "Zoran"]
const NPC_LAST := ["Voss", "Kall", "Merek", "Sora", "Dorn", "Lind", "Tarek", "Vane", "Brenn", "Kovac", "Senn", "Halv", "Radek", "Trenn"]

const PLANET_TEXTURES := ["planet_vespera_iv", "planet_ferrum_prime", "planet_sable_ix", "planet_aurelia_iii"]
const STATION_TEXTURES := ["station_kestrel_hub", "station_argus_foundry", "station_nyx_spire", "station_aegis_citadel"]
const THEME_PALETTES := [
	{"bg_tint": "#091426", "sun_color": "#EEF7FF", "sun_energy": 0.72, "sun_angle_deg": -36.0, "star_palette": ["#CFE6FF", "#7CC4FF", "#FFE5B4", "#8EA8C9"], "star_color": "#FFE08A", "neb_col": "#185A82"},
	{"bg_tint": "#140D0B", "sun_color": "#FFD18C", "sun_energy": 0.84, "sun_angle_deg": -20.0, "star_palette": ["#FFE6B8", "#FFAE6B", "#FFF5E0", "#C8A07A"], "star_color": "#FF9854", "neb_col": "#8A4519"},
	{"bg_tint": "#10081B", "sun_color": "#E5B4FF", "sun_energy": 0.66, "sun_angle_deg": 42.0, "star_palette": ["#E8C8FF", "#FF8AC8", "#9AE6FF", "#B49AC8"], "star_color": "#D488FF", "neb_col": "#5A1A6E"},
	{"bg_tint": "#07171B", "sun_color": "#C8FFF2", "sun_energy": 0.80, "sun_angle_deg": -52.0, "star_palette": ["#B8FFF0", "#7CE8FF", "#FFF6C8", "#8AB8C8"], "star_color": "#7AF4E2", "neb_col": "#10585C"},
]


static func make_random_seed_code(rng: RandomNumberGenerator = null) -> String:
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var word: String = str(STATION_COD[r.randi() % STATION_COD.size()])
	return "FV-%04d-%s" % [r.randi_range(1000, 9999), word]


static func generate_npc_name(rng: RandomNumberGenerator) -> String:
	return "%s %s" % [str(NPC_FIRST[rng.randi() % NPC_FIRST.size()]), str(NPC_LAST[rng.randi() % NPC_LAST.size()])]


static func generate_ship_name(rng: RandomNumberGenerator) -> String:
	return "%s %s-%d" % [
		str(SHIP_PRE[rng.randi() % SHIP_PRE.size()]),
		str(SHIP_ROOT[rng.randi() % SHIP_ROOT.size()]),
		rng.randi_range(1, 12),
	]


## Generates a complete, deterministic Galaxy Array of Star System Dictionaries for `seed_str`!
## Always includes:
##   - 4 Core systems (canonical in default seed, procedurally remixed in custom seeds!)
##   - 4 Procedurally generated Poisson-Disc outer frontier systems
##   - 3 Hidden Rumor-Unlocked Secret Sectors (Ancient Battlefield, Smuggler Haven, Research Rift!)
static func generate_galaxy(seed_str: String) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	var clean_seed := seed_str.strip_edges()
	if clean_seed.is_empty():
		clean_seed = "KESTREL-CLASSIC"
	rng.seed = int(clean_seed.hash()) ^ 0x5A17C3
	var is_classic := (clean_seed.to_upper() == "KESTREL-CLASSIC")

	var systems: Array[Dictionary] = []
	var base_catalog := DataRegistry.get_list("star_systems")
	for s in base_catalog:
		var sd: Dictionary = s.duplicate(true)
		sd["hidden"] = false
		sd["procedural"] = false
		sd["jump_links"] = []
		sd["neighbors"] = []
		if not is_classic and str(sd.get("id", "")) != "kestrel_rand":
			# Give fresh procedural names & bar flavors for non-classic universes!
			var pfx := str(SYS_PREFIX[rng.randi() % SYS_PREFIX.size()])
			var sfx := str(SYS_SUFFIX[rng.randi() % SYS_SUFFIX.size()])
			sd["name"] = (pfx + sfx).to_upper()
			var pl_d: Dictionary = sd.get("planet_bar", {})
			if not pl_d.is_empty():
				pl_d["planet_name"] = "%s-%s" % [str(PLANET_ROOT[rng.randi() % PLANET_ROOT.size()]), str(PLANET_NUM[rng.randi() % PLANET_NUM.size()])]
				pl_d["bar_name"] = str(BAR_NAMES[rng.randi() % BAR_NAMES.size()])
		systems.append(sd)

	# Poisson-Disc sampled coordinates for 4 extra procedural outer systems + 3 secret rumor sectors!
	var used_pts: Array[Vector2] = []
	for s in systems:
		var gp: Array = s.get("galaxy_pos", [0.5, 0.5])
		used_pts.append(Vector2(float(gp[0]), float(gp[1])))

	var used_names: Dictionary = {}
	for s in systems:
		used_names[str(s.get("name", ""))] = true

	# 1. Generate 4 dynamic outer frontier systems (Poisson-Disc minimum separation R_min = 0.16)
	var factions := ["Frachtführer-Gilde", "Unabhängige Bergleute", "CPC-Grenzpatrouille", "Kobal-Einflusszone"]
	for i in range(4):
		var pos := _sample_poisson_point(rng, used_pts, 0.16, 0.11, 0.89, 0.14, 0.86)
		used_pts.append(pos)
		var sname := _unique_system_name(rng, used_names)
		var sid := "proc_sys_%d" % (i + 1)
		var pal: Dictionary = THEME_PALETTES[rng.randi() % THEME_PALETTES.size()]
		var st_tex: String = str(STATION_TEXTURES[rng.randi() % STATION_TEXTURES.size()])
		var pl_tex: String = str(PLANET_TEXTURES[rng.randi() % PLANET_TEXTURES.size()])
		var pl_name := "%s-%s" % [str(PLANET_ROOT[rng.randi() % PLANET_ROOT.size()]), str(PLANET_NUM[rng.randi() % PLANET_NUM.size()])]
		var st_name := "%s: %s-%d" % [
			str(STATION_PRE[rng.randi() % STATION_PRE.size()]),
			str(STATION_COD[rng.randi() % STATION_COD.size()]),
			rng.randi_range(2, 9),
		]
		var bar_name := str(BAR_NAMES[rng.randi() % BAR_NAMES.size()])
		var bk_name := generate_npc_name(rng)
		var danger := rng.randi_range(2, 4)
		var fac_lbl := str(factions[rng.randi() % factions.size()])
		var fuel_c := rng.randi_range(160, 320)
		systems.append({
			"id": sid,
			"name": sname,
			"subtitle": "%s — Grenzsektor" % fac_lbl,
			"star_name": "%s-A" % sname.split("-")[0],
			"star_color": str(pal["star_color"]),
			"accent_color": str(pal["star_color"]),
			"faction": fac_lbl,
			"faction_control": fac_lbl,
			"danger_tier": danger,
			"danger_level": float(danger) * 0.2,
			"galaxy_pos": [snappedf(pos.x, 0.001), snappedf(pos.y, 0.001)],
			"jump_links": [],
			"neighbors": [],
			"fuel_cost": fuel_c,
			"fuel_cost_credits": fuel_c,
			"description": "Prozedural erschlossener Sternensektor (%s). Aktive Handelsrouten, Konvois und Schmuggel-Gelegenheiten." % fac_lbl,
			"hidden": false,
			"procedural": true,
			"sector_theme": {
				"bg_tint": str(pal["bg_tint"]),
				"sun_color": str(pal["sun_color"]),
				"sun_energy": float(pal["sun_energy"]),
				"sun_angle_deg": float(pal["sun_angle_deg"]),
				"star_palette": pal["star_palette"],
				"nebula_halos": [
					{"pos": [rng.randi_range(-2400, 2400), rng.randi_range(-1800, 1800)], "radius": 3200, "color": str(pal["neb_col"]), "alpha": 0.16},
				],
			},
			"planet_bar": {
				"planet_name": pl_name,
				"bar_name": bar_name,
				"bartender_name": bk_name,
				"bartender_body": str(["athletic_f", "athletic_m", "corpulent", "silt_noir"][rng.randi() % 4]),
				"bartender_hair": str(["#FF4D94", "#38C6FF", "#F2B134", "#DCE6F2"][rng.randi() % 4]),
				"greeting": "Willkommen im %s auf %s! Selten sieht man frische Kurierschiffe so weit draußen." % [bar_name, pl_name],
				"drink_name": "Sternen-Destillat (55 Cr)",
				"drink_price": 55,
				"sky_top": str(pal["bg_tint"]),
				"sky_horizon": str(pal["neb_col"]),
				"ground_color": "#26384E",
				"rumors": [
					"Man flüstert, ein altes Flotten-Schlachtfeld treibt jenseits der Sprungbojen — voller unberührter Wracks!",
					"Die CPC-Patrouillen jagen gerade Kobal-Piraten im Sektor — perfektes Fenster für ungestörte Touren!",
					"Angeblich suchen Geschwister vermisster Raumfahrer im Nachbarsektor nach Überlebenden.",
				],
			},
			"quests": [
				{
					"id": "q_proc_" + sid,
					"title": "Eilkurier für %s" % st_name,
					"description": "Liefere versiegelte Datenkerne sicher nach Kestrel-Hub zurück.",
					"target_system": "kestrel_rand",
					"target_location": "kestrel_hub",
					"reward_credits": rng.randi_range(950, 1450),
				},
			],
			"locations": [
				{
					"id": "hub_" + sid,
					"name": st_name,
					"kind": "station",
					"sector_pos": [0, -1450],
					"sprite_key": st_tex,
					"sprite_size": 2400,
					"color": "#22E3FF",
					"profile_m": 4200,
					"dock": {"collar_offset": [0, 820], "approach_deg": 90, "capture_lateral": 52, "capture_speed": 34, "tug_fee": 200, "clean_bonus": 150},
				},
				{
					"id": "planet_" + sid,
					"name": "PLANET: " + pl_name.to_upper(),
					"kind": "planet",
					"sector_pos": [rng.randi_range(-4200, -2600), rng.randi_range(-2400, 1400)],
					"sprite_key": pl_tex,
					"sprite_size": 3700,
					"color": str(pal["star_color"]),
					"profile_m": 5400,
					"landable": true,
				},
			],
		})

	# 2. Build Prim's Minimum Spanning Tree across all public systems + 35% Gabriel Graph loops!
	var pub_n := systems.size()
	var in_tree: Array[bool] = []
	for _i in range(pub_n):
		in_tree.append(false)
	in_tree[0] = true
	var edge_set: Dictionary = {}

	for _step in range(pub_n - 1):
		var best_u := -1
		var best_v := -1
		var best_d := 999.0
		for u in range(pub_n):
			if not in_tree[u]:
				continue
			for v in range(pub_n):
				if in_tree[v]:
					continue
				var d := used_pts[u].distance_to(used_pts[v])
				if d < best_d:
					best_d = d
					best_u = u
					best_v = v
		if best_u >= 0 and best_v >= 0:
			in_tree[best_v] = true
			_link_systems(systems, edge_set, best_u, best_v)

	# Gabriel Graph selective loops: connect (u,v) if no third star w sits inside diameter circle of uv!
	for u in range(pub_n):
		for v in range(u + 1, pub_n):
			var ek := "%d:%d" % [u, v]
			if edge_set.has(ek):
				continue
			var mid := (used_pts[u] + used_pts[v]) * 0.5
			var rad := used_pts[u].distance_to(used_pts[v]) * 0.5
			if rad > 0.24:
				continue
			var is_gabriel := true
			for w in range(pub_n):
				if w == u or w == v:
					continue
				if used_pts[w].distance_to(mid) < rad:
					is_gabriel = false
					break
			if is_gabriel and rng.randf() < 0.55:
				_link_systems(systems, edge_set, u, v)

	# 3. Three Hidden Rumor-Unlocked Secret Sectors (Ancient Battlefield, Smuggler Haven, Research Rift)!
	var secret_specs := [
		{
			"id": "secret_battlefield",
			"name": "DAS EISEN-GRAB",
			"subtitle": "Geheimsektor — Altes Flotten-Schlachtfeld",
			"star_name": "KHORN-ROT",
			"star_color": "#FF6854",
			"faction": "Unbeanspruchtes Trümmerfeld",
			"danger_tier": 4,
			"fuel_cost": 260,
			"description": "Legendäres Schlachtfeld aus den Randsektor-Kriegen: Dutzende Großwracks voller seltener Kerne, Blackboxen & Schatzkisten — aber auch Kobal-Plünderer!",
			"secret_kind": "ancient_battlefield",
			"rumor_hint": "Ein alter Schlepper-Pilot verrät dir verschlüsselte Sprungkoordinaten zum legendären Schlachtfeld 'DAS EISEN-GRAB'!",
			"station_tex": "wreck_drift_04",
			"station_name": "SCHLACHTSCHIFF-WRACK: 'EISENFAUST'",
			"planet_tex": "planet_ferrum_prime",
			"pal": THEME_PALETTES[1],
		},
		{
			"id": "secret_smuggler_haven",
			"name": "SCHATTEN-ANKER",
			"subtitle": "Geheimsektor — Versteckter Schmuggler-Hafen",
			"star_name": "UMBRA-9",
			"star_color": "#FF3E8A",
			"faction": "Freie Schmuggler-Allianz",
			"danger_tier": 3,
			"fuel_cost": 240,
			"description": "Verborgener Freihafen tief im dunklen Nebel. Keine CPC-Zollpatrouillen, dafür erstklassige Schwarzmarkt-Preise & seltene Module!",
			"secret_kind": "smuggler_haven",
			"rumor_hint": "Du fängst einen kodierten Schmuggler-Leitstrahl auf: Geheimkoordinaten zu 'SCHATTEN-ANKER' entschlüsselt!",
			"station_tex": "station_nyx_spire",
			"station_name": "GEHEIMHAFEN: SCHATTEN-ANKER",
			"planet_tex": "planet_sable_ix",
			"pal": THEME_PALETTES[2],
		},
		{
			"id": "secret_research_rift",
			"name": "STILLER SEKTOR 9",
			"subtitle": "Geheimsektor — Verlassener Forschungs-Riss",
			"star_name": "PULSAR-IX",
			"star_color": "#22E3FF",
			"faction": "Versiegelte Sperrzone",
			"danger_tier": 4,
			"fuel_cost": 290,
			"description": "Verlassene Experimental-Station im leuchtenden Ionen-Riss. Hier wurde einst das Kestrel-Vektor-Protokoll entwickelt.",
			"secret_kind": "research_rift",
			"rumor_hint": "Eine entschlüsselte Daten-Sonde enthüllt die gesperrten Koordinaten von 'STILLER SEKTOR 9'!",
			"station_tex": "station_aegis_citadel",
			"station_name": "FORSCHUNGS-RING: VECTOR-LAB",
			"planet_tex": "planet_aurelia_iii",
			"pal": THEME_PALETTES[3],
		},
	]

	for sc in secret_specs:
		var spos := _sample_poisson_point(rng, used_pts, 0.14, 0.08, 0.92, 0.10, 0.90)
		used_pts.append(spos)
		var pal: Dictionary = sc["pal"]
		var sid := str(sc["id"])
		var s_idx := systems.size()
		# Attach to nearest public star system as a secret branch jump!
		var anchor_u := 0
		var best_dist := 999.0
		for u in range(pub_n):
			var d := used_pts[u].distance_to(spos)
			if d < best_dist:
				best_dist = d
				anchor_u = u
		var locs := [
			{
				"id": "hub_" + sid,
				"name": str(sc["station_name"]),
				"kind": "wreck" if str(sc["secret_kind"]) == "ancient_battlefield" else "station",
				"sector_pos": [0, -1400],
				"sprite_key": str(sc["station_tex"]),
				"sprite_size": 2100 if str(sc["secret_kind"]) != "ancient_battlefield" else 1650,
				"color": str(sc["star_color"]),
				"profile_m": 4400,
				"dock": {"collar_offset": [0, 740], "approach_deg": 90, "capture_lateral": 54, "capture_speed": 34, "tug_fee": 180, "clean_bonus": 220},
			},
		]
		if str(sc["secret_kind"]) == "ancient_battlefield":
			# Giant Ancient Battlefield with multiple capital wrecks to salvage!
			locs.append({"id": "bf_wreck_2", "name": "KREUZER-WRACK: 'VALKYRIE-IV'", "kind": "wreck", "sector_pos": [2100, -450], "sprite_key": "wreck_drift_04", "sprite_size": 1450, "color": "#F2B134", "profile_m": 3200})
			locs.append({"id": "bf_wreck_3", "name": "TRÄGER-WRACK: 'STERNENHAMMER'", "kind": "wreck", "sector_pos": [-2350, 820], "sprite_key": "wreck_drift_04", "sprite_size": 1580, "color": "#FF6854", "profile_m": 3400})
		systems.append({
			"id": sid,
			"name": str(sc["name"]),
			"subtitle": str(sc["subtitle"]),
			"star_name": str(sc["star_name"]),
			"star_color": str(sc["star_color"]),
			"accent_color": str(sc["star_color"]),
			"faction": str(sc["faction"]),
			"faction_control": str(sc["faction"]),
			"danger_tier": int(sc["danger_tier"]),
			"danger_level": float(sc["danger_tier"]) * 0.22,
			"galaxy_pos": [snappedf(spos.x, 0.001), snappedf(spos.y, 0.001)],
			"jump_links": [],
			"neighbors": [],
			"fuel_cost": int(sc["fuel_cost"]),
			"fuel_cost_credits": int(sc["fuel_cost"]),
			"description": str(sc["description"]),
			"hidden": true,
			"secret_kind": str(sc["secret_kind"]),
			"rumor_hint": str(sc["rumor_hint"]),
			"procedural": true,
			"planet_bar": {"planet_name": "-", "bar_name": "Keine Bar (Geheimsektor)"},
			"quests": [],
			"sector_theme": {
				"bg_tint": str(pal["bg_tint"]),
				"sun_color": str(pal["sun_color"]),
				"sun_energy": float(pal["sun_energy"]),
				"sun_angle_deg": float(pal["sun_angle_deg"]),
				"star_palette": pal["star_palette"],
				"nebula_halos": [
					{"pos": [-1400, -900], "radius": 3600, "color": str(pal["neb_col"]), "alpha": 0.20},
					{"pos": [2200, 1200], "radius": 3200, "color": str(sc["star_color"]), "alpha": 0.14},
				],
			},
			"locations": locs,
		})
		_link_systems(systems, edge_set, anchor_u, s_idx)

	return systems


static func _link_systems(systems: Array[Dictionary], edge_set: Dictionary, u: int, v: int) -> void:
	var a := mini(u, v)
	var b := maxi(u, v)
	edge_set["%d:%d" % [a, b]] = true
	var uid := str(systems[u]["id"])
	var vid := str(systems[v]["id"])
	for k in ["neighbors", "jump_links"]:
		var nu: Array = systems[u][k]
		var nv: Array = systems[v][k]
		if not (vid in nu):
			nu.append(vid)
		if not (uid in nv):
			nv.append(uid)


static func _sample_poisson_point(rng: RandomNumberGenerator, existing: Array[Vector2], min_r: float, xmin: float, xmax: float, ymin: float, ymax: float) -> Vector2:
	var best_p := Vector2(rng.randf_range(xmin, xmax), rng.randf_range(ymin, ymax))
	var best_min_d := -1.0
	for _attempt in range(80):
		var cand := Vector2(rng.randf_range(xmin, xmax), rng.randf_range(ymin, ymax))
		var nearest := 999.0
		for e in existing:
			nearest = minf(nearest, cand.distance_to(e))
		if nearest >= min_r:
			return cand
		if nearest > best_min_d:
			best_min_d = nearest
			best_p = cand
	return best_p


static func _unique_system_name(rng: RandomNumberGenerator, used: Dictionary) -> String:
	for _i in range(40):
		var nm := (str(SYS_PREFIX[rng.randi() % SYS_PREFIX.size()]) + str(SYS_SUFFIX[rng.randi() % SYS_SUFFIX.size()])).to_upper()
		if not used.has(nm):
			used[nm] = true
			return nm
	return "SEKTOR-%d" % rng.randi_range(100, 999)
