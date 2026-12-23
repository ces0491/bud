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
		"story": "The Stormfair passed over Lantern Rock in the night and dropped a robot dog with a television for a head. He came down hard. His jets came off, and so did a good many of his gears.\n\nRaff found him first. Raff finds most things first.",
		"tip": "Raff double-jumps and punches crates open. Bud scans for hidden gears and fits through small gaps.",
	},
	{
		"id": "workshop",
		"name": "The Engine Yard",
		"scene": "res://scenes/levels/workshop.tscn",
		"music": "workshop",
		"color": Palette.RED,
		"story": "Raff means to collect the Barker's reward, which means walking Bud into the Big Top. Bud doesn't object. The rest of his parts are aboard the Stormfair, and the Big Top is past all of them.\n\nThey came up the anchor chain into the Engine Yard, the works that keep the fair in the air.",
		"tip": "If your partner can't follow, they'll wait for you. Press SWAP to go back for them.",
	},
	{
		"id": "midway",
		"name": "The Midway",
		"scene": "res://scenes/levels/midway.tscn",
		"music": "midway",
		"color": Palette.WOOD,
		"story": "Past the Engine Yard is the Midway, where the Stormfair makes its money. Every stall is lit and nobody is minding any of them.\n\nThe Barker talks over Bud's screen more often now. Raff has started talking back.",
		"tip": "Once Bud has his spring back, hold the ability button to wind it. A quick tap still scans.",
	},
	{
		"id": "mirrors",
		"name": "The Hall of Mirrors",
		"scene": "res://scenes/levels/mirrors.tscn",
		"music": "mirrors",
		"color": Palette.NEON_PINK,
		"story": "The Stormfair folds flat when it moves on: stalls, rides, walls and all. The Barker has started packing up early, with Raff and Bud still aboard.\n\nThe Hall of Mirrors is folding round them. A magic lantern in its foyer is throwing pictures on the walls, and its bulb is a familiar shape.",
		"tip": "Panels on hinges fold when you work their switches. One that stands as a wall lies down as a bridge.",
	},
	{
		"id": "ghost_train",
		"name": "The Ghost Train",
		"scene": "res://scenes/levels/ghost_train.tscn",
		"music": "ghost_train",
		"color": Palette.INDIGO,
		"story": "The Ghost Train runs through a shed of painted plywood, and somebody in there is playing an organ through a speaker Bud knows.\n\nThe Barker has switched the ride on for them. Raff says he isn't frightened of plywood. Bud stays close anyway.",
		"tip": "Ghosts spring out of the floor on a timer. Their boxes rattle first, and Raff's punch lays them flat.",
	},
	{
		"id": "big_wheel",
		"name": "The Big Wheel",
		"scene": "res://scenes/levels/big_wheel.tscn",
		"music": "big_wheel",
		"color": Palette.BRASS,
		"story": "The Big Wheel turns over the middle of the fair, high enough to see the Big Top from the top. Bud's magnet is turning it, and there's a clamp up there that would fit Raff's gauntlet.\n\nRaff has stopped mentioning the reward quite so often.",
		"tip": "The gondolas stay level as the wheel turns. Ride one up and step off at the top.",
	},
	{
		"id": "rigging",
		"name": "The Rigging",
		"scene": "res://scenes/levels/rigging.tscn",
		"music": "rigging",
		"color": Palette.STORM,
		"story": "The Stormfair hangs from its gasbags on ropes and spars and not much else. The way to the Big Top runs over the top of it.\n\nBud has all his parts back. Nothing up here was built with a dog in mind, or a twelve-year-old.",
		"tip": "Everything you've found works up here. Throw Bud where Raff can't jump, then have Bud open the way for him.",
	},
	{
		"id": "bigtop",
		"name": "The Big Top",
		"scene": "res://scenes/levels/bigtop.tscn",
		"music": "bigtop",
		"color": Palette.DUSK,
		"story": "The Barker is in the ring with the reward on a stand beside him, and the Stormfair is folding the tent down round all three of them.\n\nRaff has to decide what Bud is worth before the roof does.",
		"tip": "Floors fold away on a timer in here. Wait out the rattle, then go.",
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
