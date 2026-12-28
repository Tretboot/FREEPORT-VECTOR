class_name DynamicQuestEngine
extends RefCounted
## Emergent Procedural Crew-Backstory & Secret-Sector Quest Engine (v0.1.2).
##
## Inspired by modular story-hook architectures:
##   - Every crew member rescued from a wreck receives a persistent hidden Backstory Hook
##     naming a relative/former ally (`Bruder`, `Schwester`, `Ex-Co-Pilot`, `Alter Kapitän`)
##     stationed in another star system, with a secret procedural twist:
##       * `reunion_ally`: They searched frantically for the survivor -> joyful reunion,
##         bonus Credits + reveals a Secret Sector (like the Ancient Battlefield 'Das Eisen-Grab')!
##       * `betrayer_saboteur`: THEY sabotaged the ship that left the crewmate stranded in
##         that wreck! -> Tense confrontation branching into either a Space Dogfight OR an
##         On-Board Ship Showdown right on your deck!
##   - Also handles Rumor-Driven Secret Sector Unlocks from Planet Bars & NPC Hails.

const RELATIONS := [
	{"key": "brother", "label": "Bruder", "pronoun": "er"},
	{"key": "sister", "label": "Schwester", "pronoun": "sie"},
	{"key": "ex_copilot", "label": "Ex-Co-Pilot", "pronoun": "er"},
	{"key": "old_captain", "label": "Ehemaliger Kapitän", "pronoun": "sie"},
]


## Creates a persistent emergent story hook when a survivor is rescued from a wreck!
static func create_crew_story_hook(crew_def: Dictionary, current_sys_id: String, galaxy: Array, rng: RandomNumberGenerator) -> Dictionary:
	var c_id := str(crew_def.get("id", "crew_%d" % rng.randi_range(100, 9999)))
	var c_name := str(crew_def.get("name", "Überlebender")).split("(")[0].strip_edges()
	var rel: Dictionary = RELATIONS[rng.randi() % RELATIONS.size()]
	var rel_name := GalaxyGenerator.generate_npc_name(rng)
	var is_betrayer := rng.randf() < 0.52
	var twist := "betrayer_saboteur" if is_betrayer else "reunion_ally"

	# Pick a different visible star system as the encounter destination!
	var cand_sys: Array[String] = []
	for s in galaxy:
		var sid := str(s.get("id", ""))
		if sid != current_sys_id and not bool(s.get("hidden", false)):
			cand_sys.append(sid)
	var target_sys := str(cand_sys[rng.randi() % cand_sys.size()]) if not cand_sys.is_empty() else "valkyr_guertel"

	var hook := {
		"id": "hook_%s_%d" % [c_id, rng.randi_range(100, 999)],
		"crew_id": c_id,
		"crew_name": c_name,
		"crew_profile": crew_def.get("profile", {}).duplicate(true),
		"relative_name": rel_name,
		"relative_ship": GalaxyGenerator.generate_ship_name(rng),
		"relation": str(rel["label"]),
		"twist": twist, # "reunion_ally" | "betrayer_saboteur"
		"target_system_id": target_sys,
		"stage": 0,     # 0=dormant -> 1=clue_heard -> 2=encounter_active -> 3=resolved
		"outcome": "",
		"relative_body": str(["athletic_m", "athletic_f", "silt_noir", "corpulent"][rng.randi() % 4]),
		"relative_hair": str(["#DCE6F2", "#B84A2D", "#F2B134", "#38C6FF"][rng.randi() % 4]),
	}
	return hook


## Unlocks the next still-hidden secret sector (Ancient Battlefield / Smuggler Haven / Research Rift).
static func unlock_next_secret_sector(galaxy: Array, unlocked_list: Array[String]) -> Dictionary:
	for s in galaxy:
		var sid := str(s.get("id", ""))
		if bool(s.get("hidden", false)) and not (sid in unlocked_list):
			unlocked_list.append(sid)
			return s
	return {}


## Checks whether an unresolved rescued-crew hook should fire in `system_id`!
static func find_pending_hook_for_system(hooks: Array, system_id: String) -> Dictionary:
	for h in hooks:
		if int(h.get("stage", 0)) < 2 and str(h.get("target_system_id", "")) == system_id:
			return h
	return {}


## Builds rich German dialogue text & choices for a triggered Rescued-Crew Encounter!
static func build_encounter_script(hook: Dictionary) -> Dictionary:
	var cname := str(hook.get("crew_name", "Crew"))
	var rname := str(hook.get("relative_name", "Fremder"))
	var rel := str(hook.get("relation", "Bruder"))
	var rship := str(hook.get("relative_ship", "FV Komet-4"))
	var twist := str(hook.get("twist", "reunion_ally"))

	if twist == "reunion_ally":
		return {
			"title": "WIEDERSEHEN // %s & %s" % [cname.to_upper(), rname.to_upper()],
			"is_betrayal": false,
			"intro": "Dein Funk knistert! Auf dem Schirm erscheint %s an Bord der %s — %s von deinem geretteten Crewmitglied %s!\n\n»%s!! Du lebst?! Ich habe drei Sektoren nach eurem Wrack abgesucht! Captain, danke dass du mein %s da rausgeholt hast — nimm diese Bergungsprämie und meine geheimen Sprungkoordinaten!«" % [
				rname, rship, rel, cname, cname, rel,
			],
			"choices": [
				{"id": "accept_gift", "label": "🤝 Prämie (+1.100 Cr) & Geheime Sektor-Koordinaten annehmen", "accent": "#3CE89E"},
				{"id": "invite_escort", "label": "🛡 Ruf-Empfehlung bei der Gilde (+25 Ruf & +750 Cr)", "accent": "#22E3FF"},
			],
		}
	else:
		return {
			"title": "VERRAT ENTHÜLLT // %s (%s)" % [rname.to_upper(), rship],
			"is_betrayal": true,
			"intro": "ALARM auf dem Funkschirm! %s erkennt die Stimme sofort — es ist %s (%s), Kapitän der %s!\n\n%s erstarrt: »Captain, DAS ist der Grund warum mein Schiff im Wrack gelandet ist! %s hat unsere Reaktorkühlung sabotiert und mich zum Sterben zurückgelassen!«\n\n%s grinst kalt: »Zufälle gibt's... Übergib mir %s, oder wir klären das mit Lasern!«" % [
				cname, rname, rel, rship, cname, rname, rname, cname,
			],
			"choices": [
				{"id": "space_duel", "label": "⚔ RAUMKAMPF! Waffen scharf machen & %s direkt im Sektor stellen!" % rship, "accent": "#E63956"},
				{"id": "deck_showdown", "label": "🔫 ENTER-KAMPF! Falle stellen & %s an Bord überwältigen (+1.450 Cr Beute)" % rname, "accent": "#FF3E8A"},
				{"id": "bribe_escape", "label": "💨 Störsender zünden & mit voller Kraft entkommen (kein Kampf)", "accent": "#F2B134"},
			],
		}
