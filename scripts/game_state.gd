extends Node

## Autoload: GameState - single source of truth for the live run.
## Field names and schemas follow docs/DATA_CONTRACT.md exactly.

const CatalogData = preload("res://data/catalog.gd")

const STARTING_CASH: float = 150.0
const STARTING_SHOP_REP: int = 25
const LURE_STOCK_PER_COMBO: int = 4
const BAIT_STOCK_LB: float = 20.0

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
	upgrades = {
		"aerator": false,
		"precision_scale": false,
		"coffee_urn": false,
	}


func lure_stock_key(body_id: String, color_id: String) -> String:
	return "%s_%s" % [body_id, color_id]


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
