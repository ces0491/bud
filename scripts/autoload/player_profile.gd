extends Node
## Remembers the player's progress through the levels and which of Bud's
## parts they've found. Saved to user://profile.cfg. Saves from before the
## redesign also hold a name and the Boy's look; those keys are ignored and
## dropped on the next save.

const SAVE_PATH := "user://profile.cfg"

## Which level the game scene should load next.
var current_level := "sky"
## Level id -> {"gears": int, "total": int, "stars": int, "done": bool, "intro": bool}
var progress := {}
## Ids of Bud's parts found so far (see Parts).
var parts: Array[String] = []
## Set before going to the title screen to open the level select straight away.
var open_level_select := false
## Set by "--all-parts" after "--" on the command line, for testing later
## levels: every part counts as found, and none of it is saved.
var all_parts := false
## Set by "--level=<id>" after "--", for testing: the game scene plays that
## level, and nothing is saved for the whole run.
var dev_level := ""


func _ready() -> void:
	all_parts = OS.get_cmdline_user_args().has("--all-parts")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			dev_level = arg.trim_prefix("--level=")
	load_profile()
	if not dev_level.is_empty():
		current_level = dev_level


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


# --- Bud's parts -------------------------------------------------------------------

func has_part(id: String) -> bool:
	return all_parts or parts.has(id)


func add_part(id: String) -> void:
	if all_parts or parts.has(id):
		return
	parts.append(id)
	save_profile()


## The parts Bud has back, for PlayableCharacter.apply_parts().
func owned_parts() -> Array[String]:
	return Parts.ids() if all_parts else parts.duplicate()


# --- Save / load -------------------------------------------------------------------

func save_profile() -> void:
	if not dev_level.is_empty():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("player", "current_level", current_level)
	cfg.set_value("player", "parts", parts)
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
	parts.clear()
	var saved_parts = cfg.get_value("player", "parts", [])
	if saved_parts is Array:
		for id in saved_parts:
			parts.append(String(id))
	# Saves from before the parts existed: a finished level means its part
	# was found.
	for p in Parts.LIST:
		if is_done(String(p["level"])) and not parts.has(String(p["id"])):
			parts.append(String(p["id"]))
	# Older saves only stored a single "intro seen" flag for the first level.
	if bool(cfg.get_value("player", "intro_seen", false)) and not intro_seen_for("sky"):
		var p := level_progress("sky").duplicate()
		p["intro"] = true
		progress["sky"] = p
