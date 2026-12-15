class_name Parts
extends RefCounted
## Bud's missing parts, in the order the levels give them back. Each one
## restores an ability. Ids are what saved progress is keyed by, so they
## stay fixed.
##
## "level" is the level the part is found in, "found" and "use" go on the
## card shown when it's picked up, "barker" is the Barker's reply over Bud's
## screen afterwards, and "missing" is the hint at the goal if the player
## tries to leave without it.

const LIST: Array[Dictionary] = [
	{
		"id": "jets",
		"name": "Jets",
		"level": "sky",
		"found": "Bud's jets were wedged in the rock where he came down. He's bolted them back on.",
		"use": "As Bud, hold jump in mid-air to hover.",
		"barker": "He's found his jets, then. Those are fair property, same as the dog.",
		"missing": "Bud won't leave without his jets. They came down somewhere on this rock.",
	},
	{
		"id": "plug",
		"name": "Tail plug",
		"level": "workshop",
		"found": "Bud's tail was wired into the yard's power. He's pulled it out, plug and all.",
		"use": "As Bud, press scan beside a socket to plug in. Whatever the socket runs keeps going until Bud moves.",
		"barker": "That tail was running my lifts. Bring it back attached to the rest of him.",
		"missing": "Bud won't leave without his tail. It's wired in somewhere in the yard.",
	},
]


static func get_part(id: String) -> Dictionary:
	for p in LIST:
		if p["id"] == id:
			return p
	return {}


## Id of the part found in `level_id`, or "" if it has none.
static func for_level(level_id: String) -> String:
	for p in LIST:
		if p["level"] == level_id:
			return String(p["id"])
	return ""


static func ids() -> Array[String]:
	var out: Array[String] = []
	for p in LIST:
		out.append(String(p["id"]))
	return out
