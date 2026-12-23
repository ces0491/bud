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
	{
		"id": "lamp",
		"name": "Screen lamp",
		"who": "bud",
		"level": "mirrors",
		"found": "The magic lantern in the foyer was running on Bud's screen lamp. It's back over his screen, and the hall has gone dark.",
		"use": "In the dark, Bud's screen lights the way and throws a beam the way he faces. Mirrors bounce it. As Raff, punch a mirror to turn it.",
		"barker": "Lights out in the Hall of Mirrors. The customers will think it's part of the show. It isn't.",
		"missing": "Bud won't leave without his lamp. The magic lantern in the foyer has it.",
	},
	{
		"id": "speaker",
		"name": "Speaker",
		"who": "bud",
		"level": "ghost_train",
		"found": "The ghost organ was playing through Bud's speaker. He has his voice back, and the organ has gone quiet.",
		"use": "As Bud, a tap of scan barks as well. A bark breaks glass and rings bells from across a room.",
		"barker": "That organ was the best thing in the ride. Nobody's screamed since.",
		"missing": "Bud won't leave without his speaker. The organ in the loft is playing on it.",
	},
	{
		"id": "clamp",
		"name": "Gondola clamp",
		"who": "raff",
		"level": "big_wheel",
		"found": "A clamp off one of the gondolas. It fits Raff's gauntlet, and it fits Bud.",
		"use": "As Raff, press punch beside Bud to lift him and again to throw him. You take Bud over in the air, and he can hover on the way down.",
		"barker": "Now he's throwing my dog about. I'll want that clamp back as well.",
		"missing": "Raff isn't leaving without the clamp. It came off a gondola up on the wheel.",
	},
	{
		"id": "magnet",
		"name": "Magnet",
		"who": "bud",
		"level": "big_wheel",
		"found": "The Big Wheel was turning on Bud's magnet. It's back under his chin, and the wheel has stopped.",
		"use": "As Bud, hold the ability button facing iron on a rail to pull it to him. A quick tap still scans.",
		"barker": "There are people at the top of that wheel. They'll be up there a while now.",
		"missing": "Bud won't leave without his magnet. It's turning the wheel.",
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
