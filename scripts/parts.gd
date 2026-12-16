class_name Parts
extends RefCounted
## The parts the levels give back, in order: Bud's missing parts, each of
## which restores one of his abilities, and the pieces Raff adds to his
## gauntlet. Ids are what saved progress is keyed by, so they stay fixed.
##
## "who" is the character it belongs to, "level" is the level it's found in,
## "found" and "use" go on the card shown when it's picked up, "barker" is
## the Barker's reply over Bud's screen afterwards, and "missing" is the hint
## at the goal if the player tries to leave without it.

const LIST: Array[Dictionary] = [
	{
		"id": "jets",
		"name": "Jets",
		"who": "bud",
		"level": "sky",
		"found": "Bud's jets were wedged in the rock where he came down. He's bolted them back on.",
		"use": "As Bud, hold jump in mid-air to hover.",
		"barker": "He's found his jets, then. Those are fair property, same as the dog.",
		"missing": "Bud won't leave without his jets. They came down somewhere on this rock.",
	},
	{
		"id": "plug",
		"name": "Tail plug",
		"who": "bud",
		"level": "workshop",
		"found": "Bud's tail was wired into the yard's power. He's pulled it out, plug and all.",
		"use": "As Bud, press scan beside a socket to plug in. Whatever the socket runs keeps going until Bud moves.",
		"barker": "That tail was running my lifts. Bring it back attached to the rest of him.",
		"missing": "Bud won't leave without his tail. It's wired in somewhere in the yard.",
	},
	{
		"id": "slam",
		"name": "Striker weight",
		"who": "raff",
		"level": "midway",
		"found": "The high striker paid out its weight. Raff has bolted it to his gauntlet, and he lands a good deal heavier.",
		"use": "As Raff, press punch in mid-air to slam down. It breaks cracked boards and sets off slam plates.",
		"barker": "That weight is fairground property. So is the striker, the bell and the ground you're standing on.",
		"missing": "Raff isn't leaving without the striker's weight. It's the prize for ringing the bell.",
	},
	{
		"id": "spring",
		"name": "Spring",
		"who": "bud",
		"level": "midway",
		"found": "The carousel was wound with Bud's spring. It's back on his leg, and the carousel has stopped.",
		"use": "As Bud, hold scan to wind the spring and let go to jump. The longer he winds it, the higher he goes.",
		"barker": "Somebody tell the people on the carousel it was always meant to stop there.",
		"missing": "Bud won't leave without his spring. The carousel's been running on it.",
	},
]


static func get_part(id: String) -> Dictionary:
	for p in LIST:
		if p["id"] == id:
			return p
	return {}


## Ids of the parts found in `level_id`, in the order they're listed.
static func for_level(level_id: String) -> Array[String]:
	var out: Array[String] = []
	for p in LIST:
		if p["level"] == level_id:
			out.append(String(p["id"]))
	return out


static func ids() -> Array[String]:
	var out: Array[String] = []
	for p in LIST:
		out.append(String(p["id"]))
	return out
