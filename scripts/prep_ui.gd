extends Control

## Slice 4 placeholder Phase 1 (Morning Prep) UI.
## Reads and writes live state only through GameState.
## Flow: Prep -> Counter -> Closing -> Day + 1 -> Prep.

const CatalogData = preload("res://data/catalog.gd")

const COUNTER_SCENE: String = "res://scenes/counter_ui.tscn"

## Daily dock flavor rumors (two are picked per day alongside the weather rumor_hint).
const FLAVOR_RUMORS: Array[String] = [
	"Dock talk: crappie are stacking under the bridge pilings at first light.",
	"Old-timer swears chartreuse jigs are the only thing bass will touch this week.",
	"Somebody saw whiskers moving in the deep channel - catfish are on the feed.",
	"Bluegill regulars are tipping live minnows around the weed edges.",
	"Rumor has it a trophy largemouth is sulking near the submerged timber.",
	"The spillway crowd says nightcrawlers are selling out before noon.",
]

const RUMOR_TEXT_COLOR: Color = Color(0.88, 0.94, 0.99, 1.0)
const RUMOR_PINNED_COLOR: Color = Color(0.98, 0.88, 0.58, 1.0)

@onready var day_label: Label = %DayLabel
@onready var phase_label: Label = %PhaseLabel
@onready var cash_label: Label = %CashLabel
@onready var rep_label: Label = %RepLabel
@onready var weather_label: Label = %WeatherLabel

@onready var order_label: Label = %OrderLabel
@onready var order_status_label: Label = %OrderStatusLabel
@onready var unpack_order_button: Button = %UnpackOrderButton

@onready var minnow_freshness_bar: ProgressBar = %MinnowFreshnessBar
@onready var minnow_freshness_label: Label = %MinnowFreshnessLabel
@onready var minnow_stock_label: Label = %MinnowsStockLabel
@onready var scoop_minnows_button: Button = %ScoopMinnowsButton
@onready var nightcrawler_freshness_bar: ProgressBar = %NightcrawlerFreshnessBar
@onready var nightcrawler_freshness_label: Label = %NightcrawlerFreshnessLabel
@onready var nightcrawler_stock_label: Label = %NightcrawlerStockLabel
@onready var scoop_nightcrawlers_button: Button = %ScoopNightcrawlersButton
@onready var freshness_status_label: Label = %FreshnessStatusLabel

@onready var conditions_label: Label = %ConditionsLabel

@onready var rumor_list: VBoxContainer = %RumorList
@onready var pinned_status_label: Label = %PinnedStatusLabel

@onready var open_store_button: Button = %OpenStoreButton

var _rumor_notes: Array[String] = []
var _rumor_panels: Array[PanelContainer] = []
var _rumor_note_labels: Array[Label] = []
var _rumor_buttons: Array[Button] = []
var _rumor_style_normal: StyleBoxFlat = _make_rumor_style(false)
var _rumor_style_pinned: StyleBoxFlat = _make_rumor_style(true)


func _ready() -> void:
	GameState.phase = "prep"
	unpack_order_button.pressed.connect(_on_unpack_order_pressed)
	scoop_minnows_button.pressed.connect(_on_scoop_pressed.bind("minnows"))
	scoop_nightcrawlers_button.pressed.connect(_on_scoop_pressed.bind("nightcrawlers"))
	open_store_button.pressed.connect(_on_open_store_pressed)
	_build_rumor_board()
	_refresh_all()


func _refresh_all() -> void:
	_refresh_top_bar()
	_refresh_orders()
	_refresh_freshness()
	_refresh_conditions()
	_refresh_rumors()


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


func _refresh_orders() -> void:
	var parts: PackedStringArray = []
	for bait_id in CatalogData.LIVE_BAIT:
		var lbs: float = float(GameState.pending_orders.get(str(bait_id), 0.0))
		if lbs > 0.0:
			parts.append("%s: %.2f lb" % [_bait_name(str(bait_id)), lbs])
	# Include any pending keys that are not in the live-bait catalog, just in case.
	for key in GameState.pending_orders:
		if CatalogData.LIVE_BAIT.has(key):
			continue
		var extra_lbs: float = float(GameState.pending_orders[key])
		if extra_lbs > 0.0:
			parts.append("%s: %.2f lb" % [str(key), extra_lbs])

	if parts.is_empty():
		order_label.text = "No pending deliveries."
		unpack_order_button.disabled = true
	else:
		order_label.text = "Deliveries waiting on the dock: %s" % " | ".join(parts)
		unpack_order_button.disabled = false


func _refresh_freshness() -> void:
	_refresh_freshness_row(
		"minnows",
		minnow_freshness_bar,
		minnow_freshness_label,
		minnow_stock_label,
		scoop_minnows_button
	)
	_refresh_freshness_row(
		"nightcrawlers",
		nightcrawler_freshness_bar,
		nightcrawler_freshness_label,
		nightcrawler_stock_label,
		scoop_nightcrawlers_button
	)


func _refresh_freshness_row(
	bait_id: String,
	bar: ProgressBar,
	label: Label,
	stock_label: Label,
	scoop_button: Button
) -> void:
	var value: int = clampi(int(GameState.freshness.get(bait_id, 0)), 0, 100)
	var in_stock: float = float(GameState.stock.get(bait_id, 0.0))
	bar.value = value
	label.text = "Freshness: %d / 100" % value
	stock_label.text = "Stock: %.2f lb" % in_stock
	scoop_button.disabled = value >= 100 or in_stock + 0.0001 < GameState.SCOOP_STOCK_LB


func _refresh_conditions() -> void:
	var weather: Dictionary = GameState.current_weather
	if weather.is_empty():
		conditions_label.text = "Weather report unavailable."
		return
	conditions_label.text = "Weather: %s (%s)\nWater Clarity: %s  |  Pressure: %s  |  Water Temp: %d F" % [
		str(weather.get("name", "Unknown")),
		str(weather.get("id", "")),
		str(weather.get("water_clarity", "-")),
		str(weather.get("pressure", "-")),
		int(weather.get("water_temp_f", 0)),
	]


func _daily_rumors() -> Array[String]:
	var rumors: Array[String] = []
	var weather_hint: String = str(GameState.current_weather.get("rumor_hint", "")).strip_edges()
	if weather_hint.is_empty():
		weather_hint = "No weather rumor on the dock this morning."
	rumors.append(weather_hint)

	var count: int = FLAVOR_RUMORS.size()
	if count > 0:
		var weather_id: String = str(GameState.current_weather.get("id", ""))
		var first_index: int = posmod(GameState.day * 2 + posmod(weather_id.hash(), count), count)
		rumors.append(FLAVOR_RUMORS[first_index])
		if count > 1:
			var second_index: int = posmod(first_index + maxi(1, count / 2), count)
			rumors.append(FLAVOR_RUMORS[second_index])
	return rumors


func _build_rumor_board() -> void:
	for child in rumor_list.get_children():
		rumor_list.remove_child(child)
		child.queue_free()
	_rumor_notes.clear()
	_rumor_panels.clear()
	_rumor_note_labels.clear()
	_rumor_buttons.clear()

	for note in _daily_rumors():
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 8)
		panel.add_child(margin)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		margin.add_child(row)

		var note_label := Label.new()
		note_label.text = note
		note_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note_label.add_theme_font_size_override("font_size", 15)
		note_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(note_label)

		var pin_button := Button.new()
		pin_button.custom_minimum_size = Vector2(112, 36)
		pin_button.add_theme_font_size_override("font_size", 14)
		pin_button.pressed.connect(_on_pin_rumor_pressed.bind(_rumor_notes.size()))
		row.add_child(pin_button)

		rumor_list.add_child(panel)
		_rumor_notes.append(note)
		_rumor_panels.append(panel)
		_rumor_note_labels.append(note_label)
		_rumor_buttons.append(pin_button)


func _make_rumor_style(is_pinned: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if is_pinned:
		style.bg_color = Color(0.215686, 0.184314, 0.101961, 1.0)
		style.border_color = Color(0.95, 0.82, 0.48, 1.0)
		style.set_border_width_all(2)
	else:
		style.bg_color = Color(0.129412, 0.188235, 0.235294, 1.0)
		style.border_color = Color(0.235294, 0.333333, 0.4, 1.0)
		style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	return style


func _refresh_rumors() -> void:
	var pinned: String = GameState.pinned_rumor
	for i in _rumor_notes.size():
		var is_pinned: bool = not pinned.is_empty() and _rumor_notes[i] == pinned
		_rumor_panels[i].add_theme_stylebox_override(
			"panel",
			_rumor_style_pinned if is_pinned else _rumor_style_normal
		)
		_rumor_note_labels[i].add_theme_color_override(
			"font_color",
			RUMOR_PINNED_COLOR if is_pinned else RUMOR_TEXT_COLOR
		)
		_rumor_buttons[i].text = "Pinned" if is_pinned else "Pin Rumor"

	if pinned.is_empty():
		pinned_status_label.text = "Pinned Rumor: none yet - pin a note to carry it to the counter."
	else:
		pinned_status_label.text = "Pinned Rumor: %s" % pinned


func _on_pin_rumor_pressed(index: int) -> void:
	if index < 0 or index >= _rumor_notes.size():
		return
	GameState.pinned_rumor = _rumor_notes[index]
	_refresh_rumors()


func _on_unpack_order_pressed() -> void:
	var received: Dictionary = GameState.receive_pending_orders()
	var parts: PackedStringArray = []
	for bait_id in received:
		var lbs: float = float(received[bait_id])
		if lbs > 0.0:
			parts.append("%.2f lb %s" % [lbs, _bait_name(str(bait_id))])
	if parts.is_empty():
		order_status_label.text = "Nothing to unpack - no pending deliveries."
	else:
		order_status_label.text = "Unpacked into stock: %s." % ", ".join(parts)
	_refresh_top_bar()
	_refresh_orders()
	_refresh_freshness()


func _on_scoop_pressed(bait_id: String) -> void:
	var bait_name: String = _bait_name(bait_id)
	if GameState.scoop_dead_bait(bait_id):
		freshness_status_label.text = "Scooped %.2f lb of dead %s. Freshness is now %d / 100." % [
			GameState.SCOOP_STOCK_LB,
			bait_name.to_lower(),
			int(GameState.freshness.get(bait_id, 0)),
		]
	elif int(GameState.freshness.get(bait_id, 100)) >= 100:
		freshness_status_label.text = "%s are already at peak freshness." % bait_name
	else:
		freshness_status_label.text = "Not enough %s in stock to scoop (need %.2f lb)." % [
			bait_name.to_lower(),
			GameState.SCOOP_STOCK_LB,
		]
	_refresh_freshness()


func _on_open_store_pressed() -> void:
	GameState.phase = "counter"
	get_tree().change_scene_to_file(COUNTER_SCENE)


func _bait_name(bait_id: String) -> String:
	var entry: Dictionary = CatalogData.LIVE_BAIT.get(bait_id, {})
	return str(entry.get("name", bait_id))
