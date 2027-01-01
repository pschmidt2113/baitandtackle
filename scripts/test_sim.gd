extends SceneTree

## Headless test runner for the Slice 1 pure simulation core.
## Run: godot --headless --path . --script res://scripts/test_sim.gd

const CatalogData = preload("res://data/catalog.gd")
const Sim = preload("res://scripts/sim_engine.gd")

const TRIP_RESULT_KEYS: Array[String] = [
	"angler_name",
	"tier",
	"outcome",
	"fish_id",
	"catch_weight_lb",
	"rep_delta",
	"trust_delta",
	"buddy_bonus",
	"reaction_line",
	"brag_polaroid",
]

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	print("=== Bait & Tackle Counter | Slice 1 Sim Tests ===")

	_test_match_scores()
	_test_persuasion()
	_test_trip_resolution()
	_test_freshness()

	print("")
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	if _failed > 0:
		print("FAILED")
		quit(1)
	else:
		print("ALL TESTS PASSED")
		quit(0)


func _test_match_scores() -> void:
	print("")
	print("[Match Score]")
	var bass: Dictionary = CatalogData.FISH["largemouth_bass"]
	var clear: Dictionary = CatalogData.WEATHER["clear"]
	var storm: Dictionary = CatalogData.WEATHER["storm"]

	var high: int = Sim.calculate_match_score(
		{"body_id": "jig", "color_id": "chartreuse"},
		"nightcrawlers",
		clear,
		bass
	)
	_check("High match: bass + jig/chartreuse + nightcrawlers + clear", high == 100, "%d/100" % high)

	var partial: int = Sim.calculate_match_score(
		{"body_id": "topwater", "color_id": "chartreuse"},
		"minnows",
		clear,
		bass
	)
	_check("Partial match: bass + topwater/chartreuse + minnows + clear", partial == 75, "%d/100" % partial)

	var low: int = Sim.calculate_match_score(
		{"body_id": "spinner", "color_id": "firetiger"},
		"minnows",
		storm,
		bass
	)
	_check("Low match: bass + spinner/firetiger + minnows + storm", low == 0, "%d/100" % low)


func _test_persuasion() -> void:
	print("")
	print("[Persuasion]")
	# Extreme stats force chance to 0.0 or 1.0, keeping these checks deterministic.
	var cases: Array[Dictionary] = [
		{"tier": "rookie", "label": "Rookie (favorable)", "trust": 100, "skill": 0, "rep": 100, "expected": true},
		{"tier": "rookie", "label": "Rookie (unfavorable)", "trust": 0, "skill": 100, "rep": 0, "expected": false},
		{"tier": "mid", "label": "Mid (favorable)", "trust": 100, "skill": 0, "rep": 100, "expected": true},
		{"tier": "mid", "label": "Mid (unfavorable)", "trust": 0, "skill": 100, "rep": 0, "expected": false},
		{"tier": "pro", "label": "Pro (favorable)", "trust": 100, "skill": 0, "rep": 100, "expected": true},
		{"tier": "pro", "label": "Pro (unfavorable)", "trust": 0, "skill": 100, "rep": 0, "expected": false},
	]
	for case in cases:
		var customer: Dictionary = _make_customer(
			str(case["tier"]),
			"Test Angler",
			int(case["trust"]),
			int(case["skill"]),
			0,
			"largemouth_bass"
		)
		var result: bool = Sim.roll_persuasion(customer, int(case["rep"]))
		_check(
			"%s persuades" % str(case["label"]),
			result == bool(case["expected"]),
			"returned %s" % str(result)
		)


func _test_trip_resolution() -> void:
	print("")
	print("[Trip Resolution]")
	var bass: Dictionary = CatalogData.FISH["largemouth_bass"]
	var cases: Array[Dictionary] = [
		{
			"label": "Skunked",
			"angler": _make_customer("rookie", "Maya", 10, 50, 20, "largemouth_bass"),
			"match_score": 10,
			"followed_advice": false,
			"expected_outcome": "skunked",
			"expected_weight": 0.0,
			"expected_rep": -2,
			"expected_trust": -1,
			"expected_buddy": 0,
			"expected_polaroid": false,
		},
		{
			"label": "Average",
			"angler": _make_customer("mid", "Jonah", 30, 50, 50, "largemouth_bass"),
			"match_score": 35,
			"followed_advice": false,
			"expected_outcome": "average",
			"expected_weight": 1.36,
			"expected_rep": 0,
			"expected_trust": 0,
			"expected_buddy": 0,
			"expected_polaroid": false,
		},
		{
			"label": "Keeper",
			"angler": _make_customer("pro", "Elena", 75, 60, 60, "largemouth_bass"),
			"match_score": 55,
			"followed_advice": true,
			"expected_outcome": "keeper",
			"expected_weight": 3.89,
			"expected_rep": 2,
			"expected_trust": 2,
			"expected_buddy": 2,
			"expected_polaroid": false,
		},
		{
			"label": "Trophy",
			"angler": _make_customer("pro", "Dex", 80, 80, 80, "largemouth_bass"),
			"match_score": 70,
			"followed_advice": true,
			"expected_outcome": "trophy",
			"expected_weight": 5.3,
			"expected_rep": 4,
			"expected_trust": 3,
			"expected_buddy": 3,
			"expected_polaroid": true,
		},
	]

	for case in cases:
		var angler: Dictionary = case["angler"]
		var match_score: int = int(case["match_score"])
		var followed_advice: bool = bool(case["followed_advice"])
		var gear: Dictionary = {
			"angler": angler,
			"sold_lure": {"body_id": "jig", "color_id": "chartreuse"},
			"sold_bait_id": "nightcrawlers",
			"weighed_lb": 0.5,
			"followed_advice": followed_advice,
			"match_score": match_score,
			"sale_total": 12.5,
		}
		var result: Dictionary = Sim.resolve_angler_trip(angler, gear, match_score, bass)

		var summary: String = "outcome=%s weight=%.2f rep=%+d trust=%+d buddy=%d polaroid=%s" % [
			str(result["outcome"]),
			float(result["catch_weight_lb"]),
			int(result["rep_delta"]),
			int(result["trust_delta"]),
			int(result["buddy_bonus"]),
			str(result["brag_polaroid"]),
		]
		print("  %s -> %s" % [str(case["label"]), summary])
		print("    line: %s" % str(result["reaction_line"]))

		var keys_ok: bool = _has_exact_keys(result, TRIP_RESULT_KEYS)
		var outcome_ok: bool = str(result["outcome"]) == str(case["expected_outcome"])
		var weight_ok: bool = is_equal_approx(float(result["catch_weight_lb"]), float(case["expected_weight"]))
		var stats_ok: bool = (
			int(result["rep_delta"]) == int(case["expected_rep"])
			and int(result["trust_delta"]) == int(case["expected_trust"])
			and int(result["buddy_bonus"]) == int(case["expected_buddy"])
			and bool(result["brag_polaroid"]) == bool(case["expected_polaroid"])
		)
		var identity_ok: bool = (
			str(result["angler_name"]) == str(angler["name"])
			and str(result["tier"]) == str(angler["tier"])
			and str(result["fish_id"]) == "largemouth_bass"
			and not str(result["reaction_line"]).is_empty()
		)
		var range_ok: bool = int(result["buddy_bonus"]) >= 0 and int(result["buddy_bonus"]) <= 3
		_check(
			"%s result" % str(case["label"]),
			keys_ok and outcome_ok and weight_ok and stats_ok and identity_ok and range_ok,
			"keys=%s outcome=%s weight=%s stats=%s identity=%s range=%s" % [
				str(keys_ok), str(outcome_ok), str(weight_ok), str(stats_ok), str(identity_ok), str(range_ok)
			]
		)


func _test_freshness() -> void:
	print("")
	print("[Freshness Tick]")
	var starting: Dictionary = {"minnows": 100, "nightcrawlers": 55}
	var snapshot: Dictionary = starting.duplicate(true)

	var with_aerator: Dictionary = Sim.tick_freshness(starting, true)
	var without_aerator: Dictionary = Sim.tick_freshness(starting, false)

	print("  with aerator:    %s" % str(with_aerator))
	print("  without aerator: %s" % str(without_aerator))

	_check(
		"Aerator slows decay (minnows 100 -> 96, nightcrawlers 55 -> 51)",
		int(with_aerator["minnows"]) == 96 and int(with_aerator["nightcrawlers"]) == 51,
		str(with_aerator)
	)
	_check(
		"No aerator decays faster (minnows 100 -> 88, nightcrawlers 55 -> 43)",
		int(without_aerator["minnows"]) == 88 and int(without_aerator["nightcrawlers"]) == 43,
		str(without_aerator)
	)
	_check("Freshness clamps at 0", int(Sim.tick_freshness({"minnows": 5}, false)["minnows"]) == 0, "5 -> 0")
	_check(
		"Freshness clamps at 100",
		int(Sim.tick_freshness({"minnows": 120}, false)["minnows"]) == 100,
		"120 -> 100"
	)
	_check("Input dictionary is not mutated", starting == snapshot, str(starting))


func _make_customer(tier: String, angler_name: String, trust: int, skill: int, order: int, fish_id: String) -> Dictionary:
	return {
		"id": "test_%s_%d" % [tier, order],
		"name": angler_name,
		"tier": tier,
		"trust": trust,
		"skill": skill,
		"target_fish_id": fish_id,
		"requested_bait_id": "nightcrawlers",
		"requested_weight_lb": 4.0,
		"plan_lure": {"body_id": "jig", "color_id": "chartreuse"},
		"budget": 40.0,
		"patience_stage": 0,
	}


func _has_exact_keys(result: Dictionary, expected_keys: Array[String]) -> bool:
	if result.size() != expected_keys.size():
		return false
	for key in expected_keys:
		if not result.has(key):
			return false
	return true


func _check(label: String, passed: bool, details: String = "") -> void:
	if passed:
		_passed += 1
		print("  [PASS] %s%s" % [label, _detail_suffix(details)])
	else:
		_failed += 1
		print("  [FAIL] %s%s" % [label, _detail_suffix(details)])


func _detail_suffix(details: String) -> String:
	if details.is_empty():
		return ""
	return " | " + details
