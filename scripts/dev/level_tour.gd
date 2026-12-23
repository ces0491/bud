extends Node3D
## Saves review stills of a level from a set of fixed camera spots, with
## Raff and Bud standing at their spawns. Run windowed (headless has no
## renderer) and cap it with --quit-after in case a still fails:
##   godot --path . --resolution 1280x720 --quit-after 1200 res://scenes/dev/level_tour.tscn -- --shots=<folder> [--level=<id>]
## The level id is one from Levels.LIST; without --level it tours them all.

const RAFF_SCENE := preload("res://scenes/characters/raff.tscn")
const BUD_SCENE := preload("res://scenes/characters/bud.tscn")

## Camera spots per level id: [name, camera position, look-at point].
const VIEWS := {
	"sky": [
		["start", Vector3(0, 3.2, 10.5), Vector3(0, 1.0, 0)],
		["bridge", Vector3(4.5, 4.0, -4.0), Vector3(0, 0.5, -16)],
		["crate_plaza", Vector3(-6.0, 4.5, -11.0), Vector3(0, 0, -19)],
		["drum_plaza", Vector3(7.0, 5.0, -28.0), Vector3(0, 2, -42)],
		["tunnel_jets", Vector3(3.2, 1.9, -37.6), Vector3(3.2, 1.3, -43.0)],
		["goal", Vector3(-6.0, 11.0, -42.0), Vector3(0, 8, -52)],
		["horizon", Vector3(0, 6.0, -30.0), Vector3(10, 4, -150)],
	],
	"workshop": [
		["start", Vector3(0, 3.2, 10.5), Vector3(0, 1.0, 0)],
		["overview", Vector3(10.0, 12.0, 8.0), Vector3(0, 0, -14)],
		["striker", Vector3(3.0, 3.5, -10.5), Vector3(-2.5, 1.5, -16.5)],
		["far_end", Vector3(-8.0, 8.0, -18.0), Vector3(0, 1, -30)],
		["back_room", Vector3(-3.0, 3.2, -43.5), Vector3(1.0, 0.8, -37.0)],
	],
	"midway": [
		["start", Vector3(0, 3.2, 10.5), Vector3(0, 1.0, 0)],
		["avenue", Vector3(6.0, 6.0, 2.0), Vector3(-1, 0.5, -9)],
		["striker", Vector3(0.5, 2.6, -3.5), Vector3(-4.2, 1.5, -7.0)],
		["gate", Vector3(5.0, 4.5, -6.5), Vector3(0, 1.5, -15)],
		["carousel", Vector3(8.0, 6.5, -14.5), Vector3(0, 1.5, -24.5)],
		["carousel_close", Vector3(3.5, 3.5, -18.0), Vector3(0, 2.0, -24.5)],
		["bandstand", Vector3(-6.0, 7.0, -23.0), Vector3(1, 3.4, -36)],
		["booth", Vector3(-2.0, 7.5, -33.0), Vector3(3.6, 6.5, -40.5)],
		["goal", Vector3(-3.0, 7.5, -48.5), Vector3(0, 4, -55)],
		["horizon", Vector3(0, 8.0, -40.0), Vector3(20, 0, -150)],
	],
	"mirrors": [
		["start", Vector3(0, 3.2, 10.5), Vector3(0, 1.0, 0)],
		["foyer", Vector3(6.5, 4.0, -4.5), Vector3(2, 0.8, -12.5)],
		["gallery", Vector3(-6.0, 4.5, -15.0), Vector3(4, 1.0, -26.4)],
		["fold_room", Vector3(7.5, 5.5, -31.0), Vector3(-3, 0, -40)],
		["stage", Vector3(-7.0, 5.0, -47.5), Vector3(0.5, 1.0, -60)],
		["goal", Vector3(-5.0, 8.0, -56.0), Vector3(0, 4.3, -64.5)],
	],
	"ghost_train": [
		["start", Vector3(0, 3.2, 10.5), Vector3(0, 1.0, 2)],
		["tunnel", Vector3(3.0, 3.5, -5.0), Vector3(0, 0.5, -18)],
		["ride", Vector3(4.0, 5.0, -24.0), Vector3(0, 0, -40)],
		["organ", Vector3(5.5, 5.0, -50.0), Vector3(-5, 3.4, -57)],
		["glass_hall", Vector3(5.5, 4.5, -64.0), Vector3(-1, 1.5, -76)],
		["attic", Vector3(-5.0, 7.0, -74.0), Vector3(0, 4.3, -88)],
		["horizon", Vector3(0, 8.0, -40.0), Vector3(20, 0, -150)],
	],
	"big_wheel": [
		["start", Vector3(0, 3.2, 12.0), Vector3(0, 1.0, 2)],
		["wheel", Vector3(10.0, 6.0, 2.0), Vector3(0, 8, -22)],
		["deck", Vector3(-6.0, 16.0, -10.0), Vector3(2, 14, -18)],
		["tower", Vector3(6.0, 21.0, -10.0), Vector3(14, 18.4, -18)],
		["cart", Vector3(20.0, 24.0, -8.0), Vector3(27, 20, -17.5)],
		["horizon", Vector3(0, 16.0, -5.0), Vector3(20, 0, -150)],
	],
	"rigging": [
		["start", Vector3(0, 3.2, 10.0), Vector3(0, 1.0, 0)],
		["spar", Vector3(4.0, 4.0, -2.0), Vector3(0, 0, -16)],
		["bridge", Vector3(5.0, 5.0, -20.0), Vector3(0, 0, -34)],
		["cart", Vector3(6.0, 6.0, -36.0), Vector3(0, 2, -52)],
		["gasbag", Vector3(-5.0, 6.5, -62.5), Vector3(2, 3.4, -70)],
		["top", Vector3(-5.0, 9.0, -78.0), Vector3(5, 5, -88)],
		["horizon", Vector3(0, 8.0, -40.0), Vector3(20, 0, -150)],
	],
	"bigtop": [
		["start", Vector3(0, 3.5, 13.0), Vector3(0, 1.0, 0)],
		["ring", Vector3(8.0, 6.0, 8.0), Vector3(-2, 2, -6)],
		["seats", Vector3(4.5, 4.0, -9.0), Vector3(0, 0, -22)],
		["hall", Vector3(-5.0, 6.0, -32.5), Vector3(4, 3, -45)],
		["gap", Vector3(5.0, 5.5, -51.0), Vector3(0, 1, -64)],
		["ledge", Vector3(7.0, 9.0, -68.0), Vector3(0, 7, -84)],
		["flap", Vector3(-4.0, 10.0, -80.0), Vector3(0, 7.5, -90)],
	],
}

var _camera: Camera3D


func _ready() -> void:
	var shots := ""
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--level="):
			only = arg.trim_prefix("--level=")
	if shots.is_empty():
		push_error("level_tour needs --shots=<folder>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(shots)
	await _tour(shots, only)
	get_tree().quit()


func _tour(folder: String, only: String) -> void:
	for entry: Dictionary in Levels.LIST:
		var id: String = entry["id"]
		if entry["scene"] == "" or not VIEWS.has(id) or (only != "" and only != id):
			continue
		var level: Node3D = load(entry["scene"]).instantiate()
		add_child(level)
		_stand(RAFF_SCENE, level, "RaffSpawn")
		_stand(BUD_SCENE, level, "BudSpawn")
		_camera = Camera3D.new()
		_camera.fov = 70.0
		add_child(_camera)
		_camera.make_current()
		# Let tool scripts build, particles warm up and characters settle.
		await _frames(30)
		for view: Array in VIEWS[id]:
			_camera.look_at_from_position(view[1], view[2])
			await _frames(4)
			get_viewport().get_texture().get_image().save_png(folder.path_join("%s_%s.png" % [id, view[0]]))
		_camera.queue_free()
		level.queue_free()
		await _frames(2)


func _stand(scene: PackedScene, level: Node3D, marker: String) -> void:
	var spot := level.get_node_or_null(marker) as Node3D
	if spot == null:
		return
	var c: PlayableCharacter = scene.instantiate()
	c.puppet = true
	c.position = spot.position
	level.add_child(c)
	c.place_at(spot.position)
	c.set_facing(PI * 0.85)


func _frames(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw
