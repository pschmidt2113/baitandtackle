class_name SimEngine
extends RefCounted

## Pure simulation rules for Bait & Tackle Counter.
## Keep this file free of nodes, UI, and SceneTree access.

const MATCH_WEIGHT_BODY: int = 25
const MATCH_WEIGHT_COLOR: int = 15
const MATCH_WEIGHT_BAIT: int = 25
const MATCH_WEIGHT_WEATHER: int = 20
const MATCH_WEIGHT_CLARITY: int = 15

const TIER_BASE_PERSUASION: Dictionary = {
	"rookie": 0.80,
	"mid": 0.55,
	"pro": 0.30,
}
const TIER_TRIP_BONUS: Dictionary = {
	"rookie": -5,
	"mid": 0,
	"pro": 5,
}

const OUTCOME_REP_DELTA: Dictionary = {
	"skunked": -2,
	"average": 0,
	"keeper": 2,
	"trophy": 4,
}
const OUTCOME_BASE_TRUST_DELTA: Dictionary = {
	"skunked": -1,
	"average": 0,
	"keeper": 1,
	"trophy": 2,
}
const OUTCOME_BASE_BUDDY_BONUS: Dictionary = {
	"skunked": 0,
	"average": 0,
	"keeper": 1,
	"trophy": 2,
}

const FRESHNESS_DECAY: int = 12
const FRESHNESS_DECAY_AERATOR: int = 4


## Scores how well a lure, live bait choice, and weather suit a fish. Returns 0..100.
static func calculate_match_score(lure: Dictionary, bait_id: String, weather: Dictionary, fish: Dictionary) -> int:
	var score: int = 0
	var body_id: String = str(lure.get("body_id", ""))
	var color_id: String = str(lure.get("color_id", ""))
	var weather_id: String = str(weather.get("id", ""))
	var water_clarity: String = str(weather.get("water_clarity", ""))

	var preferred_bodies: Array = fish.get("preferred_bodies", [])
	var preferred_colors: Array = fish.get("preferred_colors", [])
	var preferred_weather: Array = fish.get("preferred_weather", [])
	var preferred_clarity: Array = fish.get("preferred_clarity", [])

	if not body_id.is_empty() and preferred_bodies.has(body_id):
		score += MATCH_WEIGHT_BODY
	if not color_id.is_empty() and preferred_colors.has(color_id):
		score += MATCH_WEIGHT_COLOR
	if not bait_id.is_empty() and str(fish.get("preferred_bait", "")) == bait_id:
		score += MATCH_WEIGHT_BAIT
	if not weather_id.is_empty() and preferred_weather.has(weather_id):
		score += MATCH_WEIGHT_WEATHER
	if not water_clarity.is_empty() and preferred_clarity.has(water_clarity):
		score += MATCH_WEIGHT_CLARITY

	return clampi(score, 0, 100)


## Rolls whether advice persuades a customer. Rookies are easiest, pros hardest.
static func roll_persuasion(customer: Dictionary, shop_rep: int) -> bool:
	var tier: String = str(customer.get("tier", "rookie"))
	var base_chance: float = float(TIER_BASE_PERSUASION.get(tier, 0.45))
	var rep_modifier: float = (float(clampi(shop_rep, 0, 100)) - 50.0) * 0.008
	var trust_modifier: float = (clampf(float(customer.get("trust", 50)), 0.0, 100.0) - 50.0) * 0.004
	var skill_modifier: float = (50.0 - clampf(float(customer.get("skill", 50)), 0.0, 100.0)) * 0.004
	var chance: float = clampf(base_chance + rep_modifier + trust_modifier + skill_modifier, 0.0, 1.0)

	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	return randf() < chance


## Resolves an angler's trip into the exact Trip Result schema from DATA_CONTRACT.md.
static func resolve_angler_trip(angler: Dictionary, gear: Dictionary, match_score: int, fish: Dictionary) -> Dictionary:
	var angler_name: String = str(angler.get("name", "Angler"))
	var tier: String = str(angler.get("tier", "rookie"))
	var skill: int = clampi(int(angler.get("skill", 50)), 0, 100)
	var followed_advice: bool = bool(gear.get("followed_advice", false))
	var fish_id: String = str(fish.get("id", angler.get("target_fish_id", "")))

	# Effective trip quality: sale match + advice + angler tier + angler skill.
	var trip_score: int = clampi(match_score, 0, 100)
	if followed_advice:
		trip_score += 10
	trip_score += int(TIER_TRIP_BONUS.get(tier, 0))
	trip_score += int(roundf((float(skill) - 50.0) * 0.1))
	trip_score = clampi(trip_score, 0, 100)

	var outcome: String = "skunked"
	if trip_score >= 80:
		outcome = "trophy"
	elif trip_score >= 50:
		outcome = "keeper"
	elif trip_score >= 25:
		outcome = "average"

	var base_weight: float = maxf(float(fish.get("base_weight_lb", 1.0)), 0.0)
	var trophy_weight: float = maxf(float(fish.get("trophy_weight_lb", base_weight)), base_weight)
	var catch_weight_lb: float = 0.0
	var band_t: float = 0.0

	if outcome == "average":
		band_t = clampf((float(trip_score) - 25.0) / 25.0, 0.0, 1.0)
		catch_weight_lb = lerpf(base_weight * 0.5, base_weight * 0.95, band_t)
	elif outcome == "keeper":
		band_t = clampf((float(trip_score) - 50.0) / 30.0, 0.0, 1.0)
		catch_weight_lb = lerpf(base_weight * 0.95, trophy_weight * 0.95, band_t)
	elif outcome == "trophy":
		band_t = clampf((float(trip_score) - 80.0) / 20.0, 0.0, 1.0)
		catch_weight_lb = lerpf(trophy_weight, trophy_weight * 1.15, band_t)
	catch_weight_lb = snappedf(catch_weight_lb, 0.01)

	var rep_delta: int = int(OUTCOME_REP_DELTA.get(outcome, 0))
	var trust_delta: int = int(OUTCOME_BASE_TRUST_DELTA.get(outcome, 0))
	if followed_advice:
		trust_delta += 1

	var buddy_bonus: int = int(OUTCOME_BASE_BUDDY_BONUS.get(outcome, 0))
	if followed_advice and (outcome == "keeper" or outcome == "trophy"):
		buddy_bonus += 1
	buddy_bonus = clampi(buddy_bonus, 0, 3)

	var reaction_line: String = _reaction_line(outcome, angler_name, catch_weight_lb)
	var brag_polaroid: bool = outcome == "trophy"

	return {
		"angler_name": angler_name,
		"tier": tier,
		"outcome": outcome,
		"fish_id": fish_id,
		"catch_weight_lb": catch_weight_lb,
		"rep_delta": rep_delta,
		"trust_delta": trust_delta,
		"buddy_bonus": buddy_bonus,
		"reaction_line": reaction_line,
		"brag_polaroid": brag_polaroid,
	}


## Advances live-bait freshness by one tick. Returns a new dictionary clamped to 0..100.
static func tick_freshness(freshness: Dictionary, has_aerator: bool) -> Dictionary:
	var result: Dictionary = {}
	var decay: int = FRESHNESS_DECAY_AERATOR if has_aerator else FRESHNESS_DECAY
	for bait_id in freshness:
		var current: int = roundi(float(freshness[bait_id]))
		result[bait_id] = clampi(current - decay, 0, 100)
	return result


static func _reaction_line(outcome: String, angler_name: String, catch_weight_lb: float) -> String:
	match outcome:
		"skunked":
			return "%s came back empty-handed. That one stings." % angler_name
		"average":
			return "%s caught a few shorts. Better than a skunk!" % angler_name
		"keeper":
			return "%s landed a solid keeper at %.2f lb!" % [angler_name, catch_weight_lb]
		"trophy":
			return "%s hauled in a %.2f lb trophy! Onto the Brag Wall!" % [angler_name, catch_weight_lb]
	return "%s wrapped up the trip." % angler_name
