extends Control

## Slice 2 placeholder Phase 2 (Counter) UI.
## Reads and writes live state only through GameState and SimEngine.

const CatalogData = preload("res://data/catalog.gd")
const Sim = preload("res://scripts/sim_engine.gd")

const CLOSING_SCENE: String = "res://scenes/closing_ui.tscn"

## Placeholder flat price per lure until a lure pricing catalog exists.
const LURE_PRICE: float = 6.0
const SHIFT_STATUS_DEFAULT_COLOR: Color = Color(0.92, 0.95, 0.98, 1.0)
const SHIFT_STATUS_DONE_COLOR: Color = Color(0.55, 0.95, 0.6, 1.0)

@onready var day_label: Label = %DayLabel
@onready var phase_label: Label = %PhaseLabel
@onready var cash_label: Label = %CashLabel
@onready var rep_label: Label = %RepLabel
@onready var weather_label: Label = %WeatherLabel

@onready var customer_title: Label = %CustomerTitle
@onready var name_label: Label = %NameLabel
@onready var tier_label: Label = %TierLabel
@onready var trust_label: Label = %TrustLabel
@onready var target_fish_label: Label = %TargetFishLabel
@onready var request_label: Label = %RequestLabel
@onready var plan_lure_label: Label = %PlanLureLabel

@onready var body_option: OptionButton = %BodyOption
@onready var color_option: OptionButton = %ColorOption
@onready var bait_option: OptionButton = %BaitOption
@onready var weight_spin: SpinBox = %WeightSpin

@onready var shift_status_label: Label = %ShiftStatusLabel
@onready var result_label: Label = %ResultLabel
@onready var pinned_rumor_label: Label = %PinnedRumorLabel
@onready var stock_label: Label = %StockLabel
@onready var as_is_button: Button = %AsIsButton
@onready var push_button: Button = %PushButton
@onready var go_to_closing_button: Button = %GoToClosingButton
@onready var reset_button: Button = %ResetButton


func _ready() -> void:
	_populate_body_options()
	_populate_color_options()
	_populate_bait_options()
	as_is_button.pressed.connect(_on_as_is_pressed)
	push_button.pressed.connect(_on_push_pressed)
	go_to_closing_button.pressed.connect(_on_go_to_closing_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	_refresh_all()


func _on_as_is_pressed() -> void:
	var customer: Dictionary = _current_customer()
	if customer.is_empty():
		return
	var plan_lure: Dictionary = Dictionary(customer.get("plan_lure", {})).duplicate(true)
	var message: String = _complete_sale(
		customer,
		plan_lure,
		_selected_bait_id(),
		weight_spin.value,
		false,
		"Rang up as-is."
	)
	if not message.is_empty():
		result_label.text = message


func _on_push_pressed() -> void:
	var customer: Dictionary = _current_customer()
	if customer.is_empty():
		return
	var angler_name: String = str(customer.get("name", "Angler"))
	var chosen_lure: Dictionary = {
		"body_id": _selected_option_id(body_option),
		"color_id": _selected_option_id(color_option),
	}
	var sold_lure: Dictionary
	var followed_advice: bool
	var headline: String
	if Sim.roll_persuasion(customer, GameState.shop_rep):
		sold_lure = chosen_lure
		followed_advice = true
		headline = "%s accepted your recommendation!" % angler_name
	else:
		sold_lure = Dictionary(customer.get("plan_lure", {})).duplicate(true)
		followed_advice = false
		headline = "%s passed on the recommendation and stuck with their plan." % angler_name

	var message: String = _complete_sale(
		customer,
		sold_lure,
		_selected_bait_id(),
		weight_spin.value,
		followed_advice,
		headline
	)
	if not message.is_empty():
		result_label.text = message


func _on_go_to_closing_pressed() -> void:
	if GameState.pending_trips.size() < GameState.daily_customers.size():
		return
	GameState.phase = "closing"
	get_tree().change_scene_to_file(CLOSING_SCENE)


func _on_reset_pressed() -> void:
	GameState.reset_run()
	result_label.text = "Shift reset. Fresh stock and 3 customers ready."
	_refresh_all()


func _refresh_all() -> void:
	_refresh_top_bar()
	_refresh_pinned_rumor()
	var total: int = GameState.daily_customers.size()
	var served: int = GameState.pending_trips.size()
	if served >= total:
		_show_shift_complete(total)
	else:
		_load_customer(served, total)
	_refresh_stock_label()


func _refresh_pinned_rumor() -> void:
	if GameState.pinned_rumor.is_empty():
		pinned_rumor_label.text = "Pinned Rumor: None pinned today."
	else:
		pinned_rumor_label.text = "Pinned Rumor: %s" % GameState.pinned_rumor


func _refresh_top_bar() -> void:
	day_label.text = "Day: %d" % GameState.day
	phase_label.text = "Phase: %s" % GameState.phase
	cash_label.text = "Cash: $%.2f" % GameState.cash
	rep_label.text = "Shop Rep: %d" % GameState.shop_rep
	var weather_name: String = str(GameState.current_weather.get("name", "Unknown"))
	var weather_id: String = str(GameState.current_weather.get("id", ""))
	if weather_id.is_empty():
		weather_label.text = "Weather: %s" % weather_name
	else:
		weather_label.text = "Weather: %s (%s)" % [weather_name, weather_id]


func _load_customer(index: int, total: int) -> void:
	var customer: Dictionary = GameState.daily_customers[index]
	var remaining: int = total - index
	var fish_id: String = str(customer.get("target_fish_id", ""))
	var fish: Dictionary = CatalogData.FISH.get(fish_id, {})
	var bait_id: String = str(customer.get("requested_bait_id", ""))
	var plan_lure: Dictionary = customer.get("plan_lure", {})
	var requested_lb: float = float(customer.get("requested_weight_lb", 0.0))

	customer_title.text = "Customer %d of %d" % [index + 1, total]
	name_label.text = str(customer.get("name", "Angler"))
	tier_label.text = "Tier: %s" % _display_tier(str(customer.get("tier", "")))
	trust_label.text = "Trust: %d" % int(customer.get("trust", 0))
	target_fish_label.text = "Target Fish: %s" % str(fish.get("name", fish_id))
	request_label.text = "Requested: %.2f lb %s" % [requested_lb, _bait_name(bait_id)]
	plan_lure_label.text = "Plan Lure: %s" % _lure_name(plan_lure)

	_select_option_by_id(body_option, str(plan_lure.get("body_id", "")))
	_select_option_by_id(color_option, str(plan_lure.get("color_id", "")))
	_select_option_by_id(bait_option, bait_id)
	weight_spin.value = requested_lb

	shift_status_label.text = "Shift in progress - %d customer%s remaining." % [
		remaining,
		"" if remaining == 1 else "s",
	]
	shift_status_label.add_theme_color_override("font_color", SHIFT_STATUS_DEFAULT_COLOR)
	_set_controls_disabled(false)
	go_to_closing_button.disabled = true


func _show_shift_complete(total: int) -> void:
	customer_title.text = "All customers served"
	name_label.text = "-"
	tier_label.text = "Tier: -"
	trust_label.text = "Trust: -"
	target_fish_label.text = "Target Fish: -"
	request_label.text = "Requested: -"
	plan_lure_label.text = "Plan Lure: -"
	shift_status_label.text = "Shift Complete (%d trips queued for Phase 3)" % total
	shift_status_label.add_theme_color_override("font_color", SHIFT_STATUS_DONE_COLOR)
	_set_controls_disabled(true)
	go_to_closing_button.disabled = false


func _refresh_stock_label() -> void:
	var bait_parts: PackedStringArray = []
	for bait_id in CatalogData.LIVE_BAIT:
		bait_parts.append("%s %.2f lb" % [
			_bait_name(str(bait_id)),
			float(GameState.stock.get(str(bait_id), 0.0)),
		])
	var lure_count: int = 0
	for key in GameState.stock:
		if not CatalogData.LIVE_BAIT.has(key):
			lure_count += int(GameState.stock[key])
	stock_label.text = "Stock: %s | Lures on hand: %d | Trips queued: %d/%d" % [
		" | ".join(bait_parts),
		lure_count,
		GameState.pending_trips.size(),
		GameState.daily_customers.size(),
	]


func _complete_sale(
	customer: Dictionary,
	sold_lure: Dictionary,
	sold_bait_id: String,
	weighed_lb: float,
	followed_advice: bool,
	headline: String
) -> String:
	var body_id: String = str(sold_lure.get("body_id", ""))
	var color_id: String = str(sold_lure.get("color_id", ""))
	var lure_key: String = GameState.lure_stock_key(body_id, color_id)
	var lure_name: String = _lure_name(sold_lure)

	if weighed_lb <= 0.0:
		result_label.text = "Cannot ring up: live-bait weight must be greater than 0 lb."
		return ""
	if not GameState.stock.has(lure_key) or int(GameState.stock[lure_key]) <= 0:
		result_label.text = "Cannot ring up: %s is out of stock." % lure_name
		return ""
	var bait_stock: float = float(GameState.stock.get(sold_bait_id, 0.0))
	if bait_stock + 0.0001 < weighed_lb:
		result_label.text = "Cannot ring up: only %.2f lb of %s left in stock." % [
			bait_stock,
			_bait_name(sold_bait_id),
		]
		return ""

	var fish_id: String = str(customer.get("target_fish_id", ""))
	var fish: Dictionary = CatalogData.FISH.get(fish_id, {})
	var match_score: int = Sim.calculate_match_score(
		sold_lure,
		sold_bait_id,
		GameState.current_weather,
		fish
	)
	var bait_entry: Dictionary = CatalogData.LIVE_BAIT.get(sold_bait_id, {})
	var sale_total: float = snappedf(LURE_PRICE + weighed_lb * float(bait_entry.get("sell_price", 0.0)), 0.01)

	# Apply the sale to GameState exactly once.
	GameState.stock[lure_key] = int(GameState.stock[lure_key]) - 1
	GameState.stock[sold_bait_id] = snappedf(bait_stock - weighed_lb, 0.01)
	GameState.cash = snappedf(GameState.cash + sale_total, 0.01)
	GameState.pending_trips.append({
		"angler": customer.duplicate(true),
		"sold_lure": sold_lure.duplicate(true),
		"sold_bait_id": sold_bait_id,
		"weighed_lb": weighed_lb,
		"followed_advice": followed_advice,
		"match_score": match_score,
		"sale_total": sale_total,
	})

	_refresh_all()
	return "%s Sold %s + %.2f lb %s - $%.2f (match %d, followed_advice=%s)." % [
		headline,
		lure_name,
		weighed_lb,
		_bait_name(sold_bait_id),
		sale_total,
		match_score,
		str(followed_advice),
	]


func _set_controls_disabled(disabled: bool) -> void:
	as_is_button.disabled = disabled
	push_button.disabled = disabled
	body_option.disabled = disabled
	color_option.disabled = disabled
	bait_option.disabled = disabled
	weight_spin.editable = not disabled


func _current_customer() -> Dictionary:
	var index: int = GameState.pending_trips.size()
	if index >= GameState.daily_customers.size():
		return {}
	return GameState.daily_customers[index]


func _populate_body_options() -> void:
	body_option.clear()
	for body_id in CatalogData.LURE_BODIES:
		body_option.add_item(str(CatalogData.LURE_BODIES[body_id]))
		body_option.set_item_metadata(body_option.item_count - 1, str(body_id))


func _populate_color_options() -> void:
	color_option.clear()
	for color_id in CatalogData.LURE_COLORS:
		color_option.add_item(str(CatalogData.LURE_COLORS[color_id]))
		color_option.set_item_metadata(color_option.item_count - 1, str(color_id))


func _populate_bait_options() -> void:
	bait_option.clear()
	for bait_id in CatalogData.LIVE_BAIT:
		var entry: Dictionary = CatalogData.LIVE_BAIT[bait_id]
		bait_option.add_item(str(entry.get("name", bait_id)))
		bait_option.set_item_metadata(bait_option.item_count - 1, str(bait_id))


func _select_option_by_id(option: OptionButton, id: String) -> void:
	for i in option.item_count:
		if str(option.get_item_metadata(i)) == id:
			option.select(i)
			return
	if option.item_count > 0:
		option.select(0)


func _selected_option_id(option: OptionButton) -> String:
	var index: int = option.selected
	if index < 0 or index >= option.item_count:
		return ""
	return str(option.get_item_metadata(index))


func _selected_bait_id() -> String:
	return _selected_option_id(bait_option)


func _display_tier(tier: String) -> String:
	if tier.is_empty():
		return "-"
	return tier.capitalize()


func _lure_name(lure: Dictionary) -> String:
	var body_id: String = str(lure.get("body_id", ""))
	var color_id: String = str(lure.get("color_id", ""))
	var body_name: String = str(CatalogData.LURE_BODIES.get(body_id, body_id))
	var color_name: String = str(CatalogData.LURE_COLORS.get(color_id, color_id))
	return "%s / %s" % [body_name, color_name]


func _bait_name(bait_id: String) -> String:
	var entry: Dictionary = CatalogData.LIVE_BAIT.get(bait_id, {})
	return str(entry.get("name", bait_id))
