class_name Levels
extends RefCounted
## The list of levels, in play order. A level with an empty "scene" shows
## as "Coming soon" on the level select screen.

const LIST: Array[Dictionary] = [
	{
		"id": "sky",
		"name": "Toy Sky Island",
		"scene": "res://scenes/levels/playground.tscn",
		"music": "level",
		"color": Color(0.45, 0.7, 1.0),
		"story": "Oh no! A big gust of wind blew Bud's shiny gears all over the floating islands.\n\nTeam up with Bud to find them all and reach the flag at the very top!",
		"tip": "The Boy can double-jump.  Bud can hover, sniff and squeeze through tiny gaps.",
	},
	{
		"id": "workshop",
		"name": "Toy Workshop",
		"scene": "res://scenes/levels/workshop.tscn",
		"music": "workshop",
		"color": Color(1.0, 0.62, 0.35),
		"story": "Bud's gears rolled into the giant Toy Workshop!\n\nGates, lifts and switches everywhere. Some switches need the Boy's weight, others need Bud's paw. You'll need BOTH of you to get through!",
		"tip": "If your partner can't follow, they'll wait for you. Press SWAP to go and fetch them.",
	},
	{
		"id": "candy",
		"name": "Candy Clouds",
		"scene": "",
		"color": Color(1.0, 0.6, 0.8),
	},
	{
		"id": "beach",
		"name": "Sunny Beach",
		"scene": "",
		"color": Color(1.0, 0.85, 0.4),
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
