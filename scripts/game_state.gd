extends Node

## Autoload: GameState - single source of truth for the live run.
## Field names and schemas follow docs/DATA_CONTRACT.md exactly.

const CatalogData = preload("res://data/catalog.gd")
const Sim = preload("res://scripts/sim_engine.gd")

const STARTING_CASH: float = 150.0
const STARTING_SHOP_REP: int = 25
const LURE_STOCK_PER_COMBO: int = 4
const BAIT_STOCK_LB: float = 20.0
const SCOOP_STOCK_LB: float = 0.5
const SCOOP_FRESHNESS_BOOST: int = 8
const PATIENCE_STAGE_MAX: int = 2
const UPGRADE_COSTS: Dictionary = {
	"aerator": 80.0,
	"precision_scale": 55.0,
	"coffee_urn": 40.0,
}

var day: int = 1
var phase: String = "prep"
var cash: float = 150.0
var shop_rep: int = 25
var current_weather: Dictionary = {}
var tomorrow_weather: Dictionary = {}
var pinned_rumor: String = ""
var stock: Dictionary = {}
var freshness: Dictionary = {}
var pending_orders: Dictionary = {}
var daily_customers: Array[Dictionary] = []
var pending_trips: Array[Dictionary] = []
var buddy_queue: Array[Dictionary] = []
var brag_wall: Array[Dictionary] = []
var closing_applied: bool = false
var upgrades: Dictionary = {
	"aerator": false,
	"precision_scale": false,
	"coffee_urn": false,
}


func _ready() -> void:
	reset_run()


## Re-seeds placeholder Slice 2 test state so the counter is playable immediately.
func reset_run() -> void:
	day = 1
	phase = "counter"
	cash = STARTING_CASH
	shop_rep = STARTING_SHOP_REP

	current_weather = CatalogData.WEATHER["clear"].duplicate(true)
	tomorrow_weather = CatalogData.WEATHER["rain"].duplicate(true)
	pinned_rumor = str(current_weather.get("rumor_hint", ""))

	# Stock keys: live bait uses its bait_id -> lbs; lures use "body_color" -> qty.
	stock = {}
	for body_id in CatalogData.LURE_BODIES:
		for color_id in CatalogData.LURE_COLORS:
			stock[lure_stock_key(str(body_id), str(color_id))] = LURE_STOCK_PER_COMBO
	for bait_id in CatalogData.LIVE_BAIT:
		stock[str(bait_id)] = BAIT_STOCK_LB

	freshness = {
		"minnows": 88,
		"nightcrawlers": 92,
	}
	pending_orders = {}

	daily_customers = _build_seed_customers()
	pending_trips.clear()
	buddy_queue.clear()
	brag_wall.clear()
	closing_applied = false
	upgrades = {
		"aerator": false,
		"precision_scale": false,
		"coffee_urn": false,
	}


func lure_stock_key(body_id: String, color_id: String) -> String:
	return "%s_%s" % [body_id, color_id]


## Applies resolved Trip Results (docs/DATA_CONTRACT.md) once per closing phase.
func apply_trip_results(results: Array[Dictionary]) -> void:
	for result in results:
		shop_rep = clampi(shop_rep + int(result.get("rep_delta", 0)), 0, 100)

		var buddy_bonus: int = int(result.get("buddy_bonus", 0))
		var buddy_tier: String = str(result.get("tier", "rookie"))
		for i in buddy_bonus:
			buddy_queue.append({
				"arrive_day": day + 1 + (i % 2),
				"tier": buddy_tier,
			})

		if bool(result.get("brag_polaroid", false)):
			brag_wall.append({
				"day": day,
				"angler_name": str(result.get("angler_name", "Angler")),
				"tier": str(result.get("tier", "rookie")),
				"fish_id": str(result.get("fish_id", "")),
				"catch_weight_lb": float(result.get("catch_weight_lb", 0.0)),
				"reaction_line": str(result.get("reaction_line", "")),
			})


## Buys a one-time shop upgrade from the exact upgrades dictionary keys.
func buy_upgrade(upgrade_id: String) -> bool:
	if not upgrades.has(upgrade_id) or bool(upgrades.get(upgrade_id, false)):
		return false
	var cost: float = float(UPGRADE_COSTS.get(upgrade_id, -1.0))
	if cost < 0.0 or cash + 0.0001 < cost:
		return false
	cash = snappedf(cash - cost, 0.01)
	upgrades[upgrade_id] = true
	return true


func upgrade_cost(upgrade_id: String) -> float:
	return float(UPGRADE_COSTS.get(upgrade_id, 0.0))


## Advances an angler's soft patience one step, capped at stage 2.
func advance_patience_stage(angler: Dictionary) -> int:
	var next_stage: int = clampi(int(angler.get("patience_stage", 0)) + 1, 0, PATIENCE_STAGE_MAX)
	angler["patience_stage"] = next_stage
	return next_stage


## Clears per-customer patience tension once a sale is rung up.
func reset_patience_stage(angler: Dictionary) -> void:
	angler["patience_stage"] = 0


## Buys live bait into pending_orders, deducting wholesale cost from cash.
func order_bait(bait_id: String, lbs: float) -> bool:
	var entry: Dictionary = CatalogData.LIVE_BAIT.get(bait_id, {})
	if entry.is_empty() or lbs <= 0.0:
		return false
	var cost: float = snappedf(lbs * float(entry.get("unit_cost", 0.0)), 0.01)
	if cost > cash + 0.0001:
		return false
	cash = snappedf(cash - cost, 0.01)
	pending_orders[bait_id] = snappedf(float(pending_orders.get(bait_id, 0.0)) + lbs, 0.01)
	return true


## Delivers pending_orders into stock and clears the order. Called from Prep.
## Returns the received {bait_id: lbs} copy so the UI can report what arrived.
func receive_pending_orders() -> Dictionary:
	var received: Dictionary = pending_orders.duplicate(true)
	for bait_id in received:
		var lbs: float = float(received[bait_id])
		if lbs > 0.0:
			var key: String = str(bait_id)
			stock[key] = snappedf(float(stock.get(key, 0.0)) + lbs, 0.01)
	pending_orders = {}
	return received


## Trims a little live bait to cull dead ones, nudging freshness up. Called from Prep.
func scoop_dead_bait(bait_id: String) -> bool:
	if not CatalogData.LIVE_BAIT.has(bait_id):
		return false
	var in_stock: float = float(stock.get(bait_id, 0.0))
	if in_stock + 0.0001 < SCOOP_STOCK_LB:
		return false
	var current: int = int(freshness.get(bait_id, 0))
	if current >= 100:
		return false
	stock[bait_id] = snappedf(in_stock - SCOOP_STOCK_LB, 0.01)
	freshness[bait_id] = clampi(current + SCOOP_FRESHNESS_BOOST, 0, 100)
	return true


## Moves tomorrow_weather into current_weather and rolls a fresh forecast.
func roll_weather_forward() -> void:
	current_weather = tomorrow_weather.duplicate(true)
	if current_weather.is_empty():
		current_weather = CatalogData.WEATHER["clear"].duplicate(true)
	pinned_rumor = str(current_weather.get("rumor_hint", ""))

	var weather_ids: Array = CatalogData.WEATHER.keys()
	var next_id: String = str(weather_ids[randi() % weather_ids.size()])
	tomorrow_weather = CatalogData.WEATHER[next_id].duplicate(true)


## Closes the day: advances the day, rolls weather, ticks freshness, rebuilds
## customers (including due buddies), and lands in Prep. Pending orders are left
## untouched so they arrive as deliveries and are unpacked via receive_pending_orders().
func start_next_day() -> void:
	day += 1
	pending_trips.clear()
	roll_weather_forward()
	freshness = Sim.tick_freshness(freshness, bool(upgrades.get("aerator", false)))
	_rebuild_daily_customers()
	phase = "prep"
	closing_applied = false


func _rebuild_daily_customers() -> void:
	var customers: Array[Dictionary] = _build_seed_customers()
	var still_waiting: Array[Dictionary] = []
	for entry in buddy_queue:
		if int(entry.get("arrive_day", 0)) <= day:
			customers.append(_build_buddy_customer(entry, customers.size()))
		else:
			still_waiting.append(entry)
	buddy_queue = still_waiting
	daily_customers = customers


func _build_buddy_customer(entry: Dictionary, index: int) -> Dictionary:
	var tier: String = str(entry.get("tier", "rookie"))
	var seeds: Array[Dictionary] = _build_seed_customers()
	var template: Dictionary = {}
	for seed in seeds:
		if str(seed.get("tier", "")) == tier:
			template = seed.duplicate(true)
			break
	if template.is_empty():
		template = seeds[0].duplicate(true)
	template["id"] = "cust_buddy_%d_%d" % [day, index]
	template["name"] = "%s Buddy" % tier.capitalize()
	template["patience_stage"] = 0
	return template


func _build_seed_customers() -> Array[Dictionary]:
	return [
		{
			"id": "cust_rookie_1",
			"name": "Maya",
			"tier": "rookie",
			"trust": 65,
			"skill": 30,
			"target_fish_id": "bluegill",
			"requested_bait_id": "minnows",
			"requested_weight_lb": 0.75,
			"plan_lure": {"body_id": "crankbait", "color_id": "black_blue"},
			"budget": 30.0,
			"patience_stage": 0,
		},
		{
			"id": "cust_mid_1",
			"name": "Jonah",
			"tier": "mid",
			"trust": 50,
			"skill": 55,
			"target_fish_id": "largemouth_bass",
			"requested_bait_id": "nightcrawlers",
			"requested_weight_lb": 3.0,
			"plan_lure": {"body_id": "spinner", "color_id": "firetiger"},
			"budget": 45.0,
			"patience_stage": 0,
		},
		{
			"id": "cust_pro_1",
			"name": "Elena",
			"tier": "pro",
			"trust": 70,
			"skill": 75,
			"target_fish_id": "catfish",
			"requested_bait_id": "nightcrawlers",
			"requested_weight_lb": 5.0,
			"plan_lure": {"body_id": "spinner", "color_id": "shad"},
			"budget": 60.0,
			"patience_stage": 0,
		},
	]
