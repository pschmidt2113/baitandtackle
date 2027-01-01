# Bait & Tackle Counter — Project Map

## Architecture Rules
- UI-first, data-driven Godot 4 prototype.
- Use basic placeholder nodes (`ColorRect`, `Panel`, `Label`, `Button`, `SpinBox`, `ProgressBar`) until the full 3-day loop is fun.
- Strict separation:
  - `data/` holds static catalogs (fish, lures, bait, weather).
  - `scripts/sim_engine.gd` holds PURE math/logic (zero UI, zero scene tree calls).
  - `scripts/game_state.gd` (Autoload: `GameState`) is the single source of truth for live run state.
  - `scenes/` hold thin UI controllers that read/write only through `GameState` and `sim_engine.gd`.

## Folder & File Plan
- `res://docs/PROJECT_MAP.md` — Architecture rules and file ownership (this file).
- `res://docs/DATA_CONTRACT.md` — Exact dictionary schemas and keys (do not invent new keys).
- `res://data/catalog.gd` — Static dictionaries for Fish, Lure Bodies, Lure Colors, Live Bait, and Weather.
- `res://scripts/sim_engine.gd` — Pure logic functions: `calculate_match_score()`, `roll_persuasion()`, `resolve_angler_trip()`, `tick_freshness()`.
- `res://scripts/test_sim.gd` — Headless test script for verifying `sim_engine.gd` in Output.
- `res://scripts/game_state.gd` — Autoload (`GameState`) managing day, phase, cash, rep, stock, freshness, weather, pinned rumor, pending trips, and buddy queue.
- `res://scenes/prep_ui.tscn` + `res://scripts/prep_ui.gd` — Phase 1: Unpack order, tank freshness, weather, Rumor Board pin.
- `res://scenes/counter_ui.tscn` + `res://scripts/counter_ui.gd` — Phase 2: Customer tiers, lure/bait matching, live-bait scale, advice/persuasion, soft patience gauge.
- `res://scenes/closing_ui.tscn` + `res://scripts/closing_ui.gd` — Phase 3: Cooler Reveal, Polaroids/Brag Wall, Rep salvage, buddy queue, next-day forecast peek, stock ordering, upgrades.

## Phase Flow
Phase 1 (`"prep"`) -> Phase 2 (`"counter"`) -> Phase 3 (`"closing"`) -> Day + 1 -> Phase 1 (`"prep"`).

## AI Editing Discipline
- One goal and an explicit allowed-file list per prompt.
- Read `PROJECT_MAP.md` and `DATA_CONTRACT.md` before writing code.
- Commit to Git after every working slice.
