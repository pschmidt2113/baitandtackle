# Bait & Tackle Counter — Data Contract

Use these exact dictionary keys everywhere. Do not rename or invent synonyms (e.g., always use `shop_rep`, never `reputation`).

## 1. Enums / String IDs
- `phase`: `"prep"` | `"counter"` | `"closing"`
- `customer_tier`: `"rookie"` | `"mid"` | `"pro"`
- `trip_outcome`: `"skunked"` | `"average"` | `"keeper"` | `"trophy"`
- `weather_id`: `"clear"` | `"overcast"` | `"rain"` | `"storm"`
- `water_clarity`: `"clear"` | `"stained"` | `"murky"`
- `depth_zone`: `"top"` | `"mid"` | `"deep"`

## 2. Static Catalog Schemas (`res://data/catalog.gd`)
### Fish Entry
```gdscript
{
    "id": String,              # e.g. "largemouth_bass"
    "name": String,            # e.g. "Largemouth Bass"
    "preferred_weather": Array[String],
    "preferred_clarity": Array[String],
    "preferred_depth": String, # "top" | "mid" | "deep"
    "preferred_bodies": Array[String],
    "preferred_colors": Array[String],
    "preferred_bait": String,  # bait id
    "base_weight_lb": float,
    "trophy_weight_lb": float
}
```

### Lure Selection
```gdscript
{
    "body_id": String,         # e.g. "jig" | "crankbait" | "spinner" | "topwater"
    "color_id": String         # e.g. "chartreuse" | "shad" | "firetiger" | "black_blue"
}
```

### Live Bait Entry
```gdscript
{
    "id": String,              # e.g. "minnows" | "nightcrawlers"
    "name": String,
    "unit_cost": float,        # wholesale cost per lb
    "sell_price": float        # retail price per lb
}
```

### Weather Entry
```gdscript
{
    "id": String,              # weather_id
    "name": String,
    "water_clarity": String,   # "clear" | "stained" | "murky"
    "pressure": String,        # "rising" | "steady" | "falling"
    "water_temp_f": int,
    "rumor_hint": String
}
```

## 3. Live Entity Schemas
### Customer (`angler`)
```gdscript
{
    "id": String,
    "name": String,
    "tier": String,            # "rookie" | "mid" | "pro"
    "trust": int,              # 0..100
    "skill": int,              # 0..100
    "target_fish_id": String,
    "requested_bait_id": String,
    "requested_weight_lb": float,
    "plan_lure": Dictionary,   # { "body_id": String, "color_id": String }
    "budget": float,
    "patience_stage": int      # 0 = Chill, 1 = Antsy, 2 = Leveled Off
}
```

### Pending Trip (Queued in Phase 2, Resolved in Phase 3)
```gdscript
{
    "angler": Dictionary,
    "sold_lure": Dictionary,
    "sold_bait_id": String,
    "weighed_lb": float,
    "followed_advice": bool,
    "match_score": int,        # 0..100
    "sale_total": float
}
```

### Trip Result (Returned by `sim_engine.resolve_angler_trip()`)
```gdscript
{
    "angler_name": String,
    "tier": String,
    "outcome": String,         # "skunked" | "average" | "keeper" | "trophy"
    "fish_id": String,
    "catch_weight_lb": float,
    "rep_delta": int,
    "trust_delta": int,
    "buddy_bonus": int,        # 0..3 extra customers queued for later days
    "reaction_line": String,
    "brag_polaroid": bool
}
```

## 4. `GameState` Autoload Fields (`res://scripts/game_state.gd`)
```gdscript
var day: int = 1
var phase: String = "prep"
var cash: float = 150.0
var shop_rep: int = 25          # 0..100
var current_weather: Dictionary = {}
var tomorrow_weather: Dictionary = {}
var pinned_rumor: String = ""
var stock: Dictionary = {}      # bait_id / lure_id -> qty or float lbs
var freshness: Dictionary = {}  # bait_id -> 0..100
var pending_orders: Dictionary = {}
var daily_customers: Array[Dictionary] = []
var pending_trips: Array[Dictionary] = []
var buddy_queue: Array[Dictionary] = [] # { "arrive_day": int, "tier": String }
var brag_wall: Array[Dictionary] = []
var upgrades: Dictionary = {
    "aerator": false,
    "precision_scale": false,
    "coffee_urn": false
}
```
