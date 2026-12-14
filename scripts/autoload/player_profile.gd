extends Node
## Remembers the player's name, how they made their hero look, and their
## progress through the levels. Saved to user://profile.cfg.

const SAVE_PATH := "user://profile.cfg"
const LOOK_PROPERTIES: Array[String] = [
	"skin_color", "hair_color", "hair_style", "eye_color",
	"shirt_color", "pants_color", "shoe_color", "accent_color",
]

var player_name := ""
var appearance := BoyAppearance.new()
var bud_color := Color(1.0, 0.6, 0.2)

## Which level the game scene should load next.
var current_level := "sky"
## Level id -> {"gears": int, "total": int, "stars": int, "done": bool, "intro": bool}
var progress := {}
## Set before going to the title screen to open the level select straight away.
var open_level_select := false


func _ready() -> void:
	load_profile()


func display_name() -> String:
	var n := player_name.strip_edges()
	return n if not n.is_empty() else "Boy"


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
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "current_level", current_level)
	cfg.set_value("bud", "color", bud_color)
	cfg.set_value("progress", "levels", progress)
	for prop in LOOK_PROPERTIES:
		cfg.set_value("appearance", prop, appearance.get(prop))
	cfg.save(SAVE_PATH)


func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	player_name = str(cfg.get_value("player", "name", ""))
	current_level = str(cfg.get_value("player", "current_level", "sky"))
	bud_color = cfg.get_value("bud", "color", bud_color)
	var saved = cfg.get_value("progress", "levels", {})
	if saved is Dictionary:
		progress = saved
	# Older saves only stored a single "intro seen" flag for the first level.
	if bool(cfg.get_value("player", "intro_seen", false)) and not intro_seen_for("sky"):
		var p := level_progress("sky").duplicate()
		p["intro"] = true
		progress["sky"] = p
	for prop in LOOK_PROPERTIES:
		if cfg.has_section_key("appearance", prop):
			appearance.set(prop, cfg.get_value("appearance", prop))
