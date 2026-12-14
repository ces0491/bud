extends Node
## Remembers the player's name and how they made their hero look.
## Saved to user://profile.cfg so it survives restarts.

const SAVE_PATH := "user://profile.cfg"
const LOOK_PROPERTIES: Array[String] = [
	"skin_color", "hair_color", "hair_style", "eye_color",
	"shirt_color", "pants_color", "shoe_color", "accent_color",
]

var player_name := ""
var appearance := BoyAppearance.new()
var bud_color := Color(1.0, 0.6, 0.2)
var intro_seen := false


func _ready() -> void:
	load_profile()


func display_name() -> String:
	var n := player_name.strip_edges()
	return n if not n.is_empty() else "Boy"


func has_saved_profile() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("bud", "color", bud_color)
	cfg.set_value("player", "intro_seen", intro_seen)
	for prop in LOOK_PROPERTIES:
		cfg.set_value("appearance", prop, appearance.get(prop))
	cfg.save(SAVE_PATH)


func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	player_name = str(cfg.get_value("player", "name", ""))
	bud_color = cfg.get_value("bud", "color", bud_color)
	intro_seen = bool(cfg.get_value("player", "intro_seen", false))
	for prop in LOOK_PROPERTIES:
		if cfg.has_section_key("appearance", prop):
			appearance.set(prop, cfg.get_value("appearance", prop))
