class_name JobBoard
extends RefCounted
## Event-driven, distance-weighted pull-based Job Queue (Research Wiki 03:
## Factorio FFF #421 Sleep-When-Idle + Cosmoteer distance scoring).
## Supports emergent humorous incompetence mishaps (competence = 0.25) when
## an urgent job has no matching specialist bot available!

var _jobs: Dictionary = {} # job_id -> job dict
var _next_seq: int = 1


func post_job(
	job_type: String,
	target_tile: Vector2i,
	priority: float = 10.0,
	extra: Dictionary = {}
) -> String:
	# Deduplicate identical pending jobs on the same tile
	for j in _jobs.values():
		if str(j["job_type"]) == job_type and j["target_tile"] == target_tile and str(j["status"]) != "DONE":
			return str(j["id"])

	var jid := "job_%04d" % _next_seq
	_next_seq += 1
	var job := {
		"id": jid,
		"job_type": job_type,
		"target_tile": target_tile,
		"priority": priority,
		"status": "OPEN", # "OPEN" | "CLAIMED" | "DONE"
		"claimed_by": "",
		"extra": extra.duplicate(true),
	}
	_jobs[jid] = job
	EventBus.job_posted.emit(job)
	return jid


func get_open_count() -> int:
	var c := 0
	for j in _jobs.values():
		if str(j["status"]) == "OPEN":
			c += 1
	return c


func get_all_active_jobs() -> Array:
	var arr: Array = []
	for j in _jobs.values():
		if str(j["status"]) != "DONE":
			arr.append(j)
	return arr


func claim_best_job_for_bot(bot_id: String, bot_tile: Vector2i, bot_programs: Array, allow_mishap: bool = true) -> Dictionary:
	## Distance-weighted score: score = priority * competence / (1 + 0.18 * manhattan_dist)
	var best_job: Dictionary = {}
	var best_score := -1.0
	var best_is_mishap := false

	for j in _jobs.values():
		if str(j["status"]) != "OPEN":
			continue
		var jtype := str(j["job_type"])
		var matched := _bot_handles_job(bot_programs, jtype)
		var competence := 1.0 if matched else 0.25
		if not matched:
			# Allow non-specialist mishap ONLY for urgent emergencies (prio >= 18) so normal jobs go to specialists!
			if not allow_mishap or float(j["priority"]) < 18.0:
				continue
		var tpos: Vector2i = j["target_tile"]
		var dist := float(absi(tpos.x - bot_tile.x) + absi(tpos.y - bot_tile.y))
		var score := (float(j["priority"]) * competence) / (1.0 + 0.18 * dist)
		if score > best_score:
			best_score = score
			best_job = j
			best_is_mishap = not matched

	if best_job.is_empty():
		return {}

	best_job["status"] = "CLAIMED"
	best_job["claimed_by"] = bot_id
	best_job["is_mishap"] = best_is_mishap
	return best_job


func release_job(job_id: String) -> void:
	if _jobs.has(job_id):
		_jobs[job_id]["status"] = "OPEN"
		_jobs[job_id]["claimed_by"] = ""


func complete_job(job_id: String, bot_id: String, was_mishap: bool) -> void:
	if _jobs.has(job_id):
		_jobs[job_id]["status"] = "DONE"
		_jobs.erase(job_id)
		EventBus.job_completed.emit(job_id, bot_id, was_mishap)


func find_mishap_entry(bot_programs: Array, job_type: String) -> Dictionary:
	var fallback: Dictionary = {}
	for entry in DataRegistry.get_list("bot_mishaps"):
		var bp := str(entry.get("bot_program", "*"))
		var jt := str(entry.get("job_type", "*"))
		if bp == "*" and jt == "*":
			fallback = entry
		elif bp in bot_programs and jt == job_type:
			return entry
	return fallback if not fallback.is_empty() else {
		"bubble": "Nicht mein Modul... improvisiere!",
		"effect_note": "Fachfremder Einsatz (25%)",
		"spark_vfx": true,
	}


func _bot_handles_job(bot_programs: Array, job_type: String) -> bool:
	for prog_def in DataRegistry.get_list("bots", "programs"):
		var pid := str(prog_def.get("id", ""))
		if pid in bot_programs:
			var handles: Array = prog_def.get("handles_jobs", [])
			if job_type in handles:
				return true
	return false
