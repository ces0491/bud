extends Node
## Remembers the player's progress through the levels. Saved to
## user://profile.cfg. Saves from before the redesign also hold a name and
## the Boy's look; those keys are ignored and dropped on the next save.

const SAVE_PATH := "user://profile.cfg"

## Which level the game scene should load next.
var current_level := "sky"
## Level id -> {"gears": int, "total": int, "stars": int, "done": bool, "intro": bool}
var progress := {}
## Set before going to the title screen to open the level select straight away.
var open_level_select := false


func _ready() -> void:
	load_profile()


func has_saved_profile() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


# --- Progress --------------------------------------------------------------------

func level_progress(id: String) -> Dictionary:
	return progress.get(id, {})


func is_done(id: String) -> bool:
	return bool(level_progress(id).get("done", false))


func stars_for(id: String) -> int:
	return int(level_progress(id).get("stars", 0))


func intro_seen_for(id: String) -> bool:
	return bool(level_progress(id).get("intro", false))


func mark_intro_seen(id: String) -> void:
	var p := level_progress(id).duplicate()
	p["intro"] = true
	progress[id] = p
	save_profile()


func record_result(id: String, gears: int, total: int, stars: int) -> void:
	var p := level_progress(id).duplicate()
	p["gears"] = maxi(int(p.get("gears", 0)), gears)
	p["total"] = total
	p["stars"] = maxi(int(p.get("stars", 0)), stars)
	p["done"] = true
	progress[id] = p
	save_profile()


# --- Save / load -------------------------------------------------------------------

func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "current_level", current_level)
	cfg.set_value("progress", "levels", progress)
	cfg.save(SAVE_PATH)


func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	current_level = str(cfg.get_value("player", "current_level", "sky"))
	var saved = cfg.get_value("progress", "levels", {})
	if saved is Dictionary:
		progress = saved
	# Older saves only stored a single "intro seen" flag for the first level.
	if bool(cfg.get_value("player", "intro_seen", false)) and not intro_seen_for("sky"):
		var p := level_progress("sky").duplicate()
		p["intro"] = true
		progress["sky"] = p
