class_name Levels
extends RefCounted
## The list of levels, in play order. A level with an empty "scene" shows
## as "Coming soon" on the level select screen.

## Ids are what saved progress is keyed by, so they stay fixed when a level
## is renamed.
const LIST: Array[Dictionary] = [
	{
		"id": "sky",
		"name": "Lantern Rock",
		"scene": "res://scenes/levels/playground.tscn",
		"music": "level",
		"color": Palette.TEAL,
		"story": "The Stormfair passed over Lantern Rock in the night and left gears scattered across the islands.\n\nRaff wants them, and so, for reasons of his own, does Bud. Collect what you can and reach the pennant at the top.",
		"tip": "Raff double-jumps and punches crates open. Bud hovers, scans for hidden gears and fits through small gaps.",
	},
	{
		"id": "workshop",
		"name": "The Engine Yard",
		"scene": "res://scenes/levels/workshop.tscn",
		"music": "workshop",
		"color": Palette.RED,
		"story": "Under the big top runs the yard that keeps the Stormfair in the air: gates, lifts and a high striker nobody has rung in years.\n\nSome locks here want Raff's gauntlet and others want Bud's paw, so expect to swap a lot.",
		"tip": "If your partner can't follow, they'll wait for you. Press SWAP to go back for them.",
	},
	{
		"id": "midway",
		"name": "The Midway",
		"scene": "",
		"color": Palette.SIGNAL,
	},
	{
		"id": "bigtop",
		"name": "The Big Top",
		"scene": "",
		"color": Palette.DUSK,
	},
]


static func index_of(id: String) -> int:
	for i in LIST.size():
		if LIST[i]["id"] == id:
			return i
	return -1


static func get_level(id: String) -> Dictionary:
	var i := index_of(id)
	return LIST[i] if i >= 0 else LIST[0]


static func is_available(i: int) -> bool:
	return i >= 0 and i < LIST.size() and not String(LIST[i]["scene"]).is_empty()


static func is_unlocked(i: int) -> bool:
	if i == 0:
		return true
	return PlayerProfile.is_done(LIST[i - 1]["id"])


## Id of the next playable, unlocked level after `id`, or "" if none.
static func next_id(id: String) -> String:
	var i := index_of(id) + 1
	if is_available(i) and is_unlocked(i):
		return LIST[i]["id"]
	return ""
