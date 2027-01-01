class_name Catalog
extends RefCounted

## Static game catalogs. Schemas and string IDs follow docs/DATA_CONTRACT.md.

const FISH: Dictionary = {
	"largemouth_bass": {
		"id": "largemouth_bass",
		"name": "Largemouth Bass",
		"preferred_weather": ["clear", "overcast"],
		"preferred_clarity": ["clear", "stained"],
		"preferred_depth": "mid",
		"preferred_bodies": ["jig", "crankbait", "topwater"],
		"preferred_colors": ["chartreuse", "shad", "black_blue"],
		"preferred_bait": "nightcrawlers",
		"base_weight_lb": 2.0,
		"trophy_weight_lb": 5.0,
	},
	"crappie": {
		"id": "crappie",
		"name": "Crappie",
		"preferred_weather": ["overcast", "rain"],
		"preferred_clarity": ["clear", "stained"],
		"preferred_depth": "mid",
		"preferred_bodies": ["jig", "spinner"],
		"preferred_colors": ["chartreuse", "shad", "firetiger"],
		"preferred_bait": "minnows",
		"base_weight_lb": 0.75,
		"trophy_weight_lb": 2.0,
	},
	"catfish": {
		"id": "catfish",
		"name": "Catfish",
		"preferred_weather": ["rain", "storm"],
		"preferred_clarity": ["stained", "murky"],
		"preferred_depth": "deep",
		"preferred_bodies": ["jig", "crankbait"],
		"preferred_colors": ["chartreuse", "black_blue"],
		"preferred_bait": "nightcrawlers",
		"base_weight_lb": 5.0,
		"trophy_weight_lb": 20.0,
	},
	"bluegill": {
		"id": "bluegill",
		"name": "Bluegill",
		"preferred_weather": ["clear", "overcast"],
		"preferred_clarity": ["clear", "stained"],
		"preferred_depth": "top",
		"preferred_bodies": ["jig", "spinner", "topwater"],
		"preferred_colors": ["chartreuse", "shad", "firetiger"],
		"preferred_bait": "minnows",
		"base_weight_lb": 0.4,
		"trophy_weight_lb": 1.25,
	},
}

const LURE_BODIES: Dictionary = {
	"jig": "Jig",
	"crankbait": "Crankbait",
	"spinner": "Spinner",
	"topwater": "Topwater",
}

const LURE_COLORS: Dictionary = {
	"chartreuse": "Chartreuse",
	"shad": "Shad",
	"firetiger": "Firetiger",
	"black_blue": "Black & Blue",
}

const LIVE_BAIT: Dictionary = {
	"minnows": {
		"id": "minnows",
		"name": "Minnows",
		"unit_cost": 2.0,
		"sell_price": 4.5,
	},
	"nightcrawlers": {
		"id": "nightcrawlers",
		"name": "Nightcrawlers",
		"unit_cost": 1.5,
		"sell_price": 3.5,
	},
}

const WEATHER: Dictionary = {
	"clear": {
		"id": "clear",
		"name": "Clear Skies",
		"water_clarity": "clear",
		"pressure": "rising",
		"water_temp_f": 78,
		"rumor_hint": "Bluebird skies: bass and bluegill are shallow and hungry.",
	},
	"overcast": {
		"id": "overcast",
		"name": "Overcast",
		"water_clarity": "stained",
		"pressure": "steady",
		"water_temp_f": 71,
		"rumor_hint": "Cloud cover keeps fish cruising the flats; crappie should bite.",
	},
	"rain": {
		"id": "rain",
		"name": "Rain",
		"water_clarity": "stained",
		"pressure": "falling",
		"water_temp_f": 66,
		"rumor_hint": "Rain stirs up baitfish and gets catfish moving in the stained water.",
	},
	"storm": {
		"id": "storm",
		"name": "Storm",
		"water_clarity": "murky",
		"pressure": "falling",
		"water_temp_f": 62,
		"rumor_hint": "Muddy runoff after the storm - big catfish love it.",
	},
}
