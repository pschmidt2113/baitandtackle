extends Control

## Slice 3 placeholder Phase 3 (Closing) UI.
## Resolves queued trips, reveals results, previews weather, and orders stock.

const CatalogData = preload("res://data/catalog.gd")
const Sim = preload("res://scripts/sim_engine.gd")

const PREP_SCENE: String = "res://scenes/prep_ui.tscn"

@onready var day_label: Label = %DayLabel
@onready var phase_label: Label = %PhaseLabel
@onready var cash_label: Label = %CashLabel
@onready var rep_label: Label = %RepLabel
@onready var weather_label: Label = %WeatherLabel

@onready var reveal_list: VBoxContainer = %RevealList
@onready var summary_label: Label = %SummaryLabel

@onready var tomorrow_weather_label: Label = %TomorrowWeatherLabel
@onready var brag_wall_label: Label = %BragWallLabel
@onready var order_status_label: Label = %OrderStatusLabel
@onready var pending_orders_label: Label = %PendingOrdersLabel
@onready var minnow_spin: SpinBox = %MinnowSpin
@onready var nightcrawler_spin: SpinBox = %NightcrawlerSpin
@onready var buy_minnows_button: Button = %BuyMinnowsButton
@onready var buy_nightcrawlers_button: Button = %BuyNightcrawlersButton
@onready var start_next_day_button: Button = %StartNextDayButton

@onready var aerator_label: Label = %AeratorLabel
@onready var aerator_button: Button = %AeratorButton
@onready var precision_scale_label: Label = %PrecisionScaleLabel
@onready var precision_scale_button: Button = %PrecisionScaleButton
@onready var coffee_urn_label: Label = %CoffeeUrnLabel
@onready var coffee_urn_button: Button = %CoffeeUrnButton
@onready var upgrade_status_label: Label = %UpgradeStatusLabel

var resolved_results: Array[Dictionary] = []


func _ready() -> void:
	GameState.phase = "closing"
	resolved_results = _resolve_pending_trips()
	if not GameState.closing_applied:
		GameState.apply_trip_results(resolved_results)
		GameState.closing_applied = true

	buy_minnows_button.pressed.connect(_on_buy_minnows_pressed)
	buy_nightcrawlers_button.pressed.connect(_on_buy_nightcrawlers_pressed)
	start_next_day_button.pressed.connect(_on_start_next_day_pressed)
	aerator_button.pressed.connect(_on_buy_upgrade_pressed.bind("aerator"))
	precision_scale_button.pressed.connect(_on_buy_upgrade_pressed.bind("precision_scale"))
	coffee_urn_button.pressed.connect(_on_buy_upgrade_pressed.bind("coffee_urn"))

	_build_reveal_list()
	_refresh_all()


func _resolve_pending_trips() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for trip in GameState.pending_trips:
		var angler: Dictionary = trip.get("angler", {})
		var fish_id: String = str(angler.get("target_fish_id", ""))
		var fish: Dictionary = CatalogData.FISH.get(fish_id, {})
		var gear: Dictionary = {
			"angler": angler,
			"sold_lure": trip.get("sold_lure", {}),
			"sold_bait_id": str(trip.get("sold_bait_id", "")),
			"weighed_lb": float(trip.get("weighed_lb", 0.0)),
			"followed_advice": bool(trip.get("followed_advice", false)),
			"match_score": int(trip.get("match_score", 0)),
			"sale_total": float(trip.get("sale_total", 0.0)),
		}
		results.append(Sim.resolve_angler_trip(
			angler,
			gear,
			int(trip.get("match_score", 0)),
			fish
		))
	return results


func _build_reveal_list() -> void:
	for child in reveal_list.get_children():
		child.queue_free()

	if resolved_results.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No trips were queued today. The cooler is empty."
		empty_label.add_theme_font_size_override("font_size", 16)
		reveal_list.add_child(empty_label)
		return

	for result in resolved_results:
		reveal_list.add_child(_build_trip_card(result))


func _build_trip_card(result: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _make_card_style())

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	margin.add_child(box)

	var angler_name: String = str(result.get("angler_name", "Angler"))
	var tier: String = str(result.get("tier", "rookie"))
	var outcome: String = str(result.get("outcome", "skunked"))
	var catch_weight: float = float(result.get("catch_weight_lb", 0.0))
	var rep_delta: int = int(result.get("rep_delta", 0))
	var trust_delta: int = int(result.get("trust_delta", 0))
	var buddy_bonus: int = int(result.get("buddy_bonus", 0))
	var brag_polaroid: bool = bool(result.get("brag_polaroid", false))
	var reaction_line: String = str(result.get("reaction_line", ""))

	var fish_id: String = str(result.get("fish_id", ""))
	var fish: Dictionary = CatalogData.FISH.get(fish_id, {})
	var fish_name: String = str(fish.get("name", fish_id))

	var header := Label.new()
	header.text = "%s  |  Tier: %s  |  Outcome: %s  |  Fish: %s" % [
		angler_name,
		tier.capitalize(),
		outcome.capitalize(),
		fish_name,
	]
	header.add_theme_font_size_override("font_size", 18)
	header.add_theme_color_override("font_color", _outcome_color(outcome))
	box.add_child(header)

	var stats := Label.new()
	stats.text = "Catch: %.2f lb  |  Rep: %+d  |  Trust: %+d  |  Buddy Bonus: %d  |  Brag Polaroid: %s" % [
		catch_weight,
		rep_delta,
		trust_delta,
		buddy_bonus,
		"Yes" if brag_polaroid else "No",
	]
	stats.add_theme_font_size_override("font_size", 14)
	stats.add_theme_color_override("font_color", Color(0.86, 0.92, 0.97, 1.0))
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(stats)

	var reaction := Label.new()
	reaction.text = reaction_line
	reaction.add_theme_font_size_override("font_size", 14)
	reaction.add_theme_color_override("font_color", Color(0.72, 0.82, 0.9, 1.0))
	reaction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(reaction)

	return card


func _make_card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.109804, 0.160784, 0.2, 1.0)
	style.border_color = Color(0.235294, 0.333333, 0.4, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	return style


func _outcome_color(outcome: String) -> Color:
	match outcome:
		"trophy":
			return Color(0.98, 0.84, 0.36, 1.0)
		"keeper":
			return Color(0.55, 0.95, 0.6, 1.0)
		"average":
			return Color(0.78, 0.9, 1.0, 1.0)
	return Color(0.9, 0.58, 0.55, 1.0)


func _refresh_all() -> void:
	_refresh_top_bar()
	_refresh_summary()
	_refresh_tomorrow_weather()
	_refresh_brag_wall()
	_refresh_orders()
	_refresh_upgrades()


func _refresh_top_bar() -> void:
	day_label.text = "Day: %d" % GameState.day
	phase_label.text = "Phase: %s" % GameState.phase
	cash_label.text = "Cash: $%.2f" % GameState.cash
	rep_label.text = "Shop Rep: %d" % GameState.shop_rep
	var weather_name: String = str(GameState.current_weather.get("name", "Unknown"))
	weather_label.text = "Today: %s" % weather_name


func _refresh_summary() -> void:
	var total_rep: int = 0
	var total_buddies: int = 0
	var polaroids: int = 0
	for result in resolved_results:
		total_rep += int(result.get("rep_delta", 0))
		total_buddies += int(result.get("buddy_bonus", 0))
		if bool(result.get("brag_polaroid", false)):
			polaroids += 1
	summary_label.text = "Trips resolved: %d  |  Rep change: %+d (now %d)  |  Buddies queued: %d  |  New Polaroids: %d" % [
		resolved_results.size(),
		total_rep,
		GameState.shop_rep,
		total_buddies,
		polaroids,
	]


func _refresh_tomorrow_weather() -> void:
	var weather: Dictionary = GameState.tomorrow_weather
	if weather.is_empty():
		tomorrow_weather_label.text = "Forecast: unknown"
		return
	tomorrow_weather_label.text = "%s (%s)\nClarity: %s  |  Pressure: %s  |  Water: %d F\n%s" % [
		str(weather.get("name", "Unknown")),
		str(weather.get("id", "")),
		str(weather.get("water_clarity", "-")),
		str(weather.get("pressure", "-")),
		int(weather.get("water_temp_f", 0)),
		str(weather.get("rumor_hint", "")),
	]


func _refresh_brag_wall() -> void:
	if GameState.brag_wall.is_empty():
		brag_wall_label.text = "No trophy Polaroids yet."
		return
	var lines: PackedStringArray = []
	for entry in GameState.brag_wall:
		var fish_id: String = str(entry.get("fish_id", ""))
		var fish: Dictionary = CatalogData.FISH.get(fish_id, {})
		lines.append("Day %d - %s (%s) - %.2f lb %s" % [
			int(entry.get("day", 0)),
			str(entry.get("angler_name", "Angler")),
			str(entry.get("tier", "")),
			float(entry.get("catch_weight_lb", 0.0)),
			str(fish.get("name", fish_id)),
		])
	brag_wall_label.text = "\n".join(lines)


func _refresh_orders() -> void:
	var parts: PackedStringArray = []
	for bait_id in CatalogData.LIVE_BAIT:
		var entry: Dictionary = CatalogData.LIVE_BAIT[bait_id]
		var pending_lbs: float = float(GameState.pending_orders.get(str(bait_id), 0.0))
		parts.append("%s: %.2f lb ordered (in stock: %.2f lb, $%.2f/lb)" % [
			str(entry.get("name", bait_id)),
			pending_lbs,
			float(GameState.stock.get(str(bait_id), 0.0)),
			float(entry.get("unit_cost", 0.0)),
		])
	pending_orders_label.text = " | ".join(parts)


func _on_buy_minnows_pressed() -> void:
	_buy_bait("minnows", minnow_spin.value)


func _on_buy_nightcrawlers_pressed() -> void:
	_buy_bait("nightcrawlers", nightcrawler_spin.value)


func _buy_bait(bait_id: String, lbs: float) -> void:
	var entry: Dictionary = CatalogData.LIVE_BAIT.get(bait_id, {})
	var bait_name: String = str(entry.get("name", bait_id))
	if GameState.order_bait(bait_id, lbs):
		order_status_label.text = "Ordered %.2f lb of %s for $%.2f. Pay on delivery tomorrow." % [
			lbs,
			bait_name,
			snappedf(lbs * float(entry.get("unit_cost", 0.0)), 0.01),
		]
	else:
		order_status_label.text = "Cannot order %.2f lb of %s: not enough cash." % [lbs, bait_name]
	_refresh_top_bar()
	_refresh_orders()


func _on_start_next_day_pressed() -> void:
	GameState.start_next_day()
	get_tree().change_scene_to_file(PREP_SCENE)


func _refresh_upgrades() -> void:
	var rows: Array[Dictionary] = [
		{
			"id": "aerator",
			"name": "Aerator",
			"description": "overnight freshness decay 12 -> 4",
			"label": aerator_label,
			"button": aerator_button,
		},
		{
			"id": "precision_scale",
			"name": "Precision Scale",
			"description": "0.05 lb weigh-ins, +2 match when dialed in",
			"label": precision_scale_label,
			"button": precision_scale_button,
		},
		{
			"id": "coffee_urn",
			"name": "Coffee Urn",
			"description": "+1 patience cushion during Counter",
			"label": coffee_urn_label,
			"button": coffee_urn_button,
		},
	]
	for row in rows:
		var upgrade_id: String = str(row["id"])
		var owned: bool = bool(GameState.upgrades.get(upgrade_id, false))
		var cost: float = GameState.upgrade_cost(upgrade_id)
		var label: Label = row["label"]
		var button: Button = row["button"]
		if owned:
			label.text = "%s - Owned: %s" % [str(row["name"]), str(row["description"])]
			label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6, 1.0))
			button.text = "Owned"
			button.disabled = true
		else:
			label.text = "%s - $%.2f: %s" % [str(row["name"]), cost, str(row["description"])]
			label.add_theme_color_override("font_color", Color(0.86, 0.92, 0.97, 1.0))
			button.text = "Buy $%.2f" % cost
			button.disabled = false


func _on_buy_upgrade_pressed(upgrade_id: String) -> void:
	var display_name: String = _upgrade_display_name(upgrade_id)
	if bool(GameState.upgrades.get(upgrade_id, false)):
		upgrade_status_label.text = "%s is already owned." % display_name
	elif GameState.buy_upgrade(upgrade_id):
		upgrade_status_label.text = "Bought %s for $%.2f - %s." % [
			display_name,
			GameState.upgrade_cost(upgrade_id),
			_upgrade_effect_note(upgrade_id),
		]
	else:
		upgrade_status_label.text = "Cannot buy %s: need $%.2f (cash $%.2f)." % [
			display_name,
			GameState.upgrade_cost(upgrade_id),
			GameState.cash,
		]
	_refresh_top_bar()
	_refresh_upgrades()


func _upgrade_display_name(upgrade_id: String) -> String:
	match upgrade_id:
		"aerator":
			return "Aerator"
		"precision_scale":
			return "Precision Scale"
		"coffee_urn":
			return "Coffee Urn"
	return upgrade_id.capitalize()


func _upgrade_effect_note(upgrade_id: String) -> String:
	match upgrade_id:
		"aerator":
			var owned_aerator: bool = bool(GameState.upgrades.get("aerator", false))
			return "aerator active=%s, next overnight tick decays 4/night" % str(owned_aerator)
		"precision_scale":
			return "Counter weigh-ins now step 0.05 lb with +2 match when dialed in"
		"coffee_urn":
			return "Counter pushes now get a +1 patience cushion"
	return "upgrade recorded"
