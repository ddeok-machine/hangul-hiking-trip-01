extends Node3D
## The disaster scene (D2, solo): the mountain's `disaster` block (data/mountains/<id>.json) drives
## everything. A rumble intro, then word after word: the English prompt, a time bar, answer slots
## that form syllable blocks as tiles land in them, and a tray of shuffled tiles. A lava bomb
## flies from the crater and lands on the traveler when the time runs out; spelled right in time,
## it veers aside. A miss (wrong word or timeout) lands the bomb: a body-part word costs 1 heart and
## takes the part (the mannequin's pieces vanish, a stump, blood and a pool stay), a gamble costs
## 1 heart and splatters blood (D3a).
##
## D3b: a traveler is "up", "downed" (0 hearts from ordinary hits: the body slumps, alive, revivable
## later in D4) or "dead" (a fatal word missed: never revivable). A fatal word plays the death
## cutscene its data entry names (cutscene.gd: input locked, the camera pushes in); a downing plays
## the slump (no cutscene). Once nobody is left standing (in solo, at once) the ash thickens and the
## white deer eats the traveler (deer_ending.gd), the screen dims and the scene restarts:
## GameState.restart_scene() (the hearts the scene began with) and a reload, which builds a whole
## body again. Esc / Options does nothing from the fatal landing on. The count reaching
## words_to_win ends it (placeholder text).
##
## Keys: p1_left / p1_right (and select_left / select_right, for the arrows) move the tray cursor,
## p1_pick places its tile, tray_back takes back the last placed tile; a held direction repeats
## with the backpack list's timings. Mouse: a tile places it; a placed letter takes it back with
## everything after it. Esc / Options: the pause menu, which pauses the bar, the bomb and the intro.
##
## Launch arguments (after --): --seed=N, --difficulty=easy|so_so|hard.

const BodyState := preload("res://scenes/disaster/body_state.gd")
const WordDraw := preload("res://scenes/disaster/word_draw.gd")
const Timing := preload("res://scenes/disaster/timing.gd")
const Tray := preload("res://scenes/disaster/tray.gd")
const BodyView := preload("res://scenes/disaster/body_view.gd")
const Cutscene := preload("res://scenes/disaster/cutscene.gd")
const DeerEnding := preload("res://scenes/disaster/deer_ending.gd")
const Traveler := preload("res://scenes/foraging/traveler.gd")
const HeartsHud := preload("res://scenes/foraging/hearts_hud.gd")
const HitFx := preload("res://scenes/foraging/hit_fx.gd")
const PauseMenu := preload("res://scenes/foraging/pause_menu.gd")
const PauseMenuHud := preload("res://scenes/foraging/pause_menu_hud.gd")
const FloatLabel := preload("res://scenes/foraging/float_label.gd")
const Crossing := preload("res://scenes/animals/crossing.gd")
const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

const DIFFICULTY_ARG := "--difficulty="
const MODE := "solo"  ## D2 is solo only; co-op is D4
const UP := "up"  ## a traveler's state: standing,
const DOWNED := "downed"  ## 0 hearts from ordinary hits: slumped, alive, revivable (D4),
const DEAD := "dead"  ## a fatal word missed: never revivable
const DIRECTIONS := {"left": ["p1_left", "select_left"], "right": ["p1_right", "select_right"]}

signal word_started(entry: Dictionary)
signal word_resolved(entry: Dictionary, result: String)  ## result: "correct", "wrong" or "timeout"
signal won
signal traveler_state_changed(id: String, state: String)  ## "up", "downed" or "dead"
signal cutscene_started(kind: String)
signal deer_started  ## the ash thickens: the white deer is coming
signal death_beat_started  ## the deer has eaten: the screen dims
signal restarted

## Tests: merged over the disaster block (top-level keys), a pinned seed (-1 = none) and a
## difficulty ("" = none). Set before the scene enters the tree.
static var config_override: Dictionary = {}
static var seed_override := -1
static var difficulty_override := ""

## Tests drive step() themselves when true (_process does nothing).
var manual_step := false

var config: Dictionary = {}
var scene_cfg: Dictionary = {}
var ui: Dictionary = {}
var rng := RandomNumberGenerator.new()
var seed_used := 0
var difficulty := "so_so"
var body: RefCounted
var draw: RefCounted
var timing: RefCounted
var tray: RefCounted
var traveler: Node3D
var body_view: Node3D
var hearts_hud: CanvasLayer
var gore: Dictionary = {}  ## foraging.gore_placeholder, for hit_fx.blood
var pools: Array[MeshInstance3D] = []
var camera: Camera3D
var bomb: MeshInstance3D
var bomb_launches := 0
var pause_menu
var pause_hud: CanvasLayer
var restarting := false

## "intro", "word", "gap", "won", "cutscene" (a death cutscene), "slump" (a downed body), "deer"
## (the ash, the white deer, the dim).
var state := "intro"
## Each traveler in play: UP, DOWNED or DEAD (solo: only the controlled one).
var traveler_states: Dictionary = {}
var cutscene: RefCounted
var deer_ending: RefCounted
var cutscene_kinds: Array[String] = []  ## every cutscene started, in order
var state_left := 0.0
var count := 0
var word: Dictionary = {}
var word_seconds := 0.0
var time_left := 0.0
var letters: Array[String] = []  ## the answer, in order
var tiles: Array[String] = []  ## the tray, shuffled
var used: Array[bool] = []
var placed: Array[int] = []  ## tray indices, in slot order
var cursor := 0
var last_result := ""
var last_float := ""
var hits: Array = []  ## what body.hit() returned, oldest first
var bar_ratio := 1.0

var _last_word: Dictionary = {}
var _bomb_mode := ""  ## "arc", "veer", "drop", "splash" or ""
var _bomb_from := Vector3.ZERO
var _bomb_to := Vector3.ZERO
var _bomb_t := 0.0
var _bomb_total := 0.0
var _arc_m := 0.0
var _flash_left := 0.0
var _elapsed := 0.0
var _camera_home := Vector3.ZERO
var _camera_look := Vector3.ZERO
var _hold := {}
var _hold_left := 0.0
var _repeat_delay := 0.35
var _repeat_interval := 0.1

var _prompt: Label
var _bar: Control
var _bar_fill: ColorRect
var _count_label: Label
var _slots_row: HBoxContainer
var _tray_row: HBoxContainer
var _win_label: Label
var _flash: ColorRect
var _blocks: Array[Label] = []
var _slot_buttons: Array[Button] = []
var _tile_buttons: Array[Button] = []
var _style := {}


func _ready() -> void:
	var mountain := Content.mountain(GameState.game_id)
	config = mountain.get("disaster", {}).duplicate()
	config.merge(config_override, true)
	gore = mountain["foraging"]["gore_placeholder"]
	scene_cfg = config["scene"]
	ui = scene_cfg["ui"]
	var backpack_ui: Dictionary = mountain.get("foraging", {}).get("backpack_hud", {})
	_repeat_delay = float(backpack_ui.get("repeat_delay", _repeat_delay))
	_repeat_interval = float(backpack_ui.get("repeat_interval", _repeat_interval))
	if GameState.heart_units.is_empty():  # launched with no hike running
		GameState.new_hike()
	GameState.begin_scene(String(config["scene_id"]))
	_choose_seed()
	difficulty = _choose_difficulty()
	body = BodyState.new(config, rng)
	draw = WordDraw.new(config, rng)
	timing = Timing.new(config, rng)
	tray = Tray.new(config, rng)
	_build_world()
	_build_ui()
	hearts_hud = HeartsHud.new()
	add_child(hearts_hud)
	hearts_hud.setup(mountain["foraging"]["hearts_hud"])
	pause_menu = PauseMenu.new()
	pause_hud = PauseMenuHud.new()
	add_child(pause_hud)
	pause_hud.setup(pause_menu, mountain["foraging"]["pause_menu"])
	pause_hud.chosen.connect(_on_pause_chosen)
	for id in _travelers_in_play():
		traveler_states[id] = UP
	state = "intro"
	state_left = float(scene_cfg["intro_s"])
	_refresh()


func _process(delta: float) -> void:
	if not manual_step:
		step(delta)


## Advances the scene by `delta` seconds (the intro, the bar, the bomb, the gap, the flash and a
## held direction). Nothing moves while the tree is paused: _process does not run then.
func step(delta: float) -> void:
	_elapsed += delta
	match state:
		"intro":
			state_left -= delta
			_shake()
			if state_left <= 0.0:
				camera.position = _camera_home
				_start_word()
		"word":
			time_left = maxf(time_left - delta, 0.0)
			if time_left <= 0.0:
				_bomb_place(1.0)
				_resolve("timeout")
			else:
				_bomb_place(1.0 - time_left / word_seconds)
		"gap":
			state_left -= delta
			if state_left <= 0.0:
				_start_word()
		"cutscene":
			if not cutscene.is_done:
				cutscene.tick(delta)
			else:
				state_left -= delta  # the hold after it
				if state_left <= 0.0:
					_visual_over()
		"slump":
			state_left -= delta
			if state_left <= 0.0:
				_visual_over()
		"deer":
			for event in deer_ending.tick(delta):
				if event == "beat":
					death_beat_started.emit()
				elif event == "restart":
					_restart()
	body_view.advance(delta)
	_step_bomb(delta)
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		_flash.color.a = float(ui["flash_alpha"]) * _flash_left / float(ui["flash_s"])
	_advance_repeat(delta)
	_update_bar()


# ---- Setup ----

func _choose_seed() -> void:
	if seed_override >= 0:
		seed_used = seed_override
	else:
		var arg := Crossing.seed_from_args(OS.get_cmdline_user_args())
		if arg["problem"] != "":
			push_error("%s: --seed ignored" % arg["problem"])
		if arg["found"]:
			seed_used = int(arg["seed"])
		else:
			rng.randomize()
			seed_used = rng.seed
	rng.seed = seed_used


## --difficulty=easy|so_so|hard, else the game's difficulty (GameState.difficulty through
## difficulty_from_game), else default_difficulty.
func _choose_difficulty() -> String:
	var known: Dictionary = config["timing"]["difficulty_mult"]
	if difficulty_override != "":
		return difficulty_override
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(DIFFICULTY_ARG):
			var value := arg.substr(DIFFICULTY_ARG.length())
			if known.has(value):
				return value
			push_error("--difficulty=%s ignored: use one of %s" % [value, ", ".join(PackedStringArray(known.keys()))])
	var from_game := String(scene_cfg["difficulty_from_game"].get(GameState.difficulty, ""))
	return from_game if known.has(from_game) else String(scene_cfg["default_difficulty"])


func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = _color(scene_cfg["sky_color"])
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = _color(scene_cfg["ambient_color"])
	environment.ambient_light_energy = float(scene_cfg["ambient_energy"])
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun_cfg: Dictionary = scene_cfg["sun"]
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = _vec3(sun_cfg["rotation_deg"])
	sun.light_color = _color(sun_cfg["color"])
	sun.light_energy = float(sun_cfg["energy"])
	add_child(sun)
	var rim_cfg: Dictionary = scene_cfg["rim"]
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = float(rim_cfg["radius"])
	rim_mesh.bottom_radius = float(rim_cfg["radius"])
	rim_mesh.height = float(rim_cfg["height"])
	var rim := Traveler.gray_mesh(rim_mesh, _color(rim_cfg["color"]))
	rim.name = "Rim"
	rim.position = _vec3(rim_cfg["center"])
	add_child(rim)
	var crater_cfg: Dictionary = scene_cfg["crater"]
	var crater_mesh := CylinderMesh.new()
	crater_mesh.top_radius = float(crater_cfg["radius"])
	crater_mesh.bottom_radius = float(crater_cfg["radius"])
	crater_mesh.height = float(crater_cfg["height"])
	var crater := MeshInstance3D.new()
	crater.name = "Crater"
	crater.mesh = crater_mesh
	crater.material_override = _glow(_color(crater_cfg["color"]), float(crater_cfg["emission_energy"]))
	crater.position = _vec3(crater_cfg["center"])
	add_child(crater)
	var glow := OmniLight3D.new()
	glow.light_color = _color(crater_cfg["color"])
	glow.light_energy = float(crater_cfg["light_energy"])
	glow.omni_range = float(crater_cfg["light_range_m"])
	glow.position = crater.position + Vector3.UP * float(crater_cfg["light_height_m"])
	add_child(glow)
	var traveler_cfg: Dictionary = scene_cfg["traveler"]
	traveler = Traveler.new()
	traveler.setup(GameState.controlled, _color(traveler_cfg["colors"][GameState.controlled]))
	add_child(traveler)
	traveler.position = _vec3(traveler_cfg["position"])
	traveler.rotation_degrees.y = 180.0  # the nose box (-z) faces the camera
	traveler.get_node("Pivot").visible = false  # the capsule: the mannequin replaces it
	body_view = BodyView.new()
	body_view.setup(scene_cfg["body"], _color(traveler_cfg["colors"][GameState.controlled]))
	traveler.add_child(body_view)
	var bomb_cfg: Dictionary = scene_cfg["bomb"]
	var sphere := SphereMesh.new()
	sphere.radius = float(bomb_cfg["radius_m"])
	sphere.height = 2.0 * float(bomb_cfg["radius_m"])
	bomb = MeshInstance3D.new()
	bomb.name = "LavaBomb"
	bomb.mesh = sphere
	bomb.material_override = _glow(_color(bomb_cfg["color"]), float(bomb_cfg["emission_energy"]))
	bomb.visible = false
	add_child(bomb)
	var cam_cfg: Dictionary = scene_cfg["camera"]
	camera = Camera3D.new()
	camera.fov = float(cam_cfg["fov"])
	add_child(camera)
	camera.look_at_from_position(_vec3(cam_cfg["position"]), _vec3(cam_cfg["look_at"]))
	camera.current = true
	_camera_home = camera.position
	_camera_look = _vec3(cam_cfg["look_at"])


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DisasterHud"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = _color(ui["flash_color"], 0.0)
	root.add_child(_flash)
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = float(ui["prompt_top_px"])
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	_prompt = _label(int(ui["prompt_font_size"]), _color(ui["prompt_color"]))
	top.add_child(_prompt)
	var bar_size := _vec2(ui["bar_size"])
	_bar = Control.new()
	_bar.custom_minimum_size = bar_size
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_bar)
	var bar_back := ColorRect.new()
	bar_back.color = _color(ui["bar_back_color"])
	bar_back.size = bar_size
	bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(bar_back)
	_bar_fill = ColorRect.new()
	_bar_fill.color = _color(ui["bar_color"])
	_bar_fill.size = bar_size
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_bar_fill)
	_count_label = _label(int(ui["count_font_size"]), _color(ui["text_color"]))
	top.add_child(_count_label)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -float(ui["bottom_px"])
	bottom.add_theme_constant_override("separation", int(ui["row_gap_px"]))
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	_slots_row = HBoxContainer.new()
	_slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_slots_row.add_theme_constant_override("separation", int(ui["tile_gap_px"]))
	_slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_slots_row)
	_tray_row = HBoxContainer.new()
	_tray_row.name = "Tray"
	_tray_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tray_row.add_theme_constant_override("separation", int(ui["tile_gap_px"]))
	_tray_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_tray_row)
	_win_label = _label(int(ui["win_font_size"]), _color(ui["prompt_color"]))
	_win_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_win_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_win_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_win_label.text = String(ui["win_text"])
	_win_label.visible = false
	root.add_child(_win_label)
	_style["tile"] = _box(_color(ui["tile_color"]), Color.TRANSPARENT, 0)
	_style["cursor"] = _box(_color(ui["tile_color"]), _color(ui["cursor_color"]), int(ui["cursor_border_px"]))
	_style["used"] = _box(_color(ui["tile_used_color"]), Color.TRANSPARENT, 0)
	_style["used_cursor"] = _box(_color(ui["tile_used_color"]), _color(ui["cursor_color"]), int(ui["cursor_border_px"]))
	_style["slot"] = _box(_color(ui["slot_color"]), Color.TRANSPARENT, 0)


# ---- The word loop ----

func _start_word() -> void:
	word = draw.next_word(body, _last_word)
	_last_word = word
	word_seconds = timing.roll(word, difficulty)
	time_left = word_seconds
	var built: Dictionary = tray.build(word)
	letters.assign(built["letters"])
	tiles.assign(built["tiles"])
	used.clear()
	used.resize(tiles.size())
	used.fill(false)
	placed.clear()
	cursor = 0
	last_result = ""
	_launch_bomb()
	state = "word"
	_build_word_ui()
	_refresh()
	word_started.emit(word)


## The word is over: "correct", "wrong" (every slot filled, not the word) or "timeout".
func _resolve(result: String) -> void:
	last_result = result
	var correct := result == "correct"
	var gained: int = draw.count_for(word, correct)
	count += gained
	if correct:
		_say(String(ui["plus_text"]) % gained, false)
		_bomb_go("veer", _vec3(scene_cfg["bomb"]["veer_to"]), float(scene_cfg["bomb"]["veer_s"]), float(scene_cfg["bomb"]["veer_arc_m"]))
	elif result != "timeout":
		_bomb_go("drop", _bomb_target(), float(scene_cfg["bomb"]["miss_drop_s"]), 0.0)
	_stop_repeat()
	if draw.is_done(count, MODE):
		state = "won"
		_refresh()
		word_resolved.emit(word, result)
		won.emit()
		return
	state = "gap"
	state_left = float(scene_cfg["gap_s"])
	_refresh()
	if result == "timeout":
		_land_on_traveler()  # at once; a wrong word lands when its bomb has dropped (_step_bomb)
	word_resolved.emit(word, result)


func is_won() -> bool:
	return state == "won"


func words_to_win() -> int:
	return draw.words_to_win(MODE)


# ---- Tray input (the keys and the mouse end up here) ----

## A tray key: "left", "right", "place" or "back". Only while a word is up.
func press(action: String) -> void:
	if state != "word":
		return
	match action:
		"left", "right":
			cursor = _next_free(cursor, -1 if action == "left" else 1)
			_refresh()
		"place":
			if place_tile(cursor):
				if used[cursor] and state == "word":
					cursor = _next_free(cursor, 1)
				_refresh()
		"back":
			take_back_last()


## Puts tray tile `index` in the next empty slot. False if it cannot go (used, no word, full).
## The last slot filled checks the word at once.
func place_tile(index: int) -> bool:
	if state != "word" or index < 0 or index >= tiles.size() or used[index] or placed.size() >= letters.size():
		return false
	used[index] = true
	placed.append(index)
	if placed.size() == letters.size():
		var spelled: Array[String] = []
		for i in placed:
			spelled.append(tiles[i])
		_resolve("correct" if spelled == letters else "wrong")
	else:
		_refresh()
	return true


## Takes back the last placed tile. False if none.
func take_back_last() -> bool:
	if state != "word" or placed.is_empty():
		return false
	used[placed.pop_back()] = false
	_refresh()
	return true


## Takes back the tile in slot `slot` and every tile after it. False if that slot is empty.
func take_back_from(slot: int) -> bool:
	if state != "word" or slot < 0 or slot >= placed.size():
		return false
	while placed.size() > slot:
		used[placed.pop_back()] = false
	_refresh()
	return true


## The mouse on tray tile `index`.
func click_tile(index: int) -> void:
	place_tile(index)


## The mouse on answer slot `slot`.
func click_slot(slot: int) -> void:
	take_back_from(slot)


## The next unused tile from `from` in direction `step` (wrapping); `from` itself if all are used.
func _next_free(from: int, step: int) -> int:
	var n := tiles.size()
	for k in range(1, n + 1):
		var i := posmod(from + step * k, n)
		if not used[i]:
			return i
	return from


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		open_pause_menu()
		get_viewport().set_input_as_handled()
		return
	var action := tray_action(event)
	if action == "":
		return
	get_viewport().set_input_as_handled()
	press(action)
	if DIRECTIONS.has(action):
		_hold = {"action": action}
		_hold_left = _repeat_delay


## The tray action `event` presses: "left", "right", "place", "back" or "".
static func tray_action(event: InputEvent) -> String:
	for direction in DIRECTIONS:
		for name in DIRECTIONS[direction]:
			if InputPrompts.pressed(event, name):
				return direction
	if event.is_action_pressed("p1_pick"):
		return "place"
	if event.is_action_pressed("tray_back"):
		return "back"
	return ""


## A held direction steps again after the backpack list's repeat_delay, then every repeat_interval;
## it ends when none of its actions is held.
func _advance_repeat(delta: float) -> void:
	if _hold.is_empty():
		return
	var held := false
	for name in DIRECTIONS[_hold["action"]]:
		held = held or Input.is_action_pressed(name)
	if not held or state != "word":
		_stop_repeat()
		return
	_hold_left -= delta
	if _hold_left > 0.00001:
		return
	_hold_left = maxf(_hold_left + _repeat_interval, 0.0)
	press(_hold["action"])


func _stop_repeat() -> void:
	_hold = {}


func repeating() -> bool:
	return not _hold.is_empty()


# ---- The lava bomb ----

func _bomb_target() -> Vector3:
	return traveler.position + Vector3.UP * float(scene_cfg["bomb"]["target_height_m"])


func _launch_bomb() -> void:
	bomb_launches += 1
	bomb.visible = true
	bomb.scale = Vector3.ONE
	_bomb_mode = "arc"
	_bomb_from = _vec3(scene_cfg["bomb"]["from"])
	_bomb_to = _bomb_target()
	_arc_m = float(scene_cfg["bomb"]["arc_height_m"])
	_bomb_place(0.0)


## Puts the bomb at `u` (0..1) along its flight.
func _bomb_place(u: float) -> void:
	bomb.position = _bomb_from.lerp(_bomb_to, u) + Vector3.UP * _arc_m * 4.0 * u * (1.0 - u)


func _bomb_go(mode: String, to: Vector3, seconds: float, arc: float) -> void:
	_bomb_mode = mode
	_bomb_from = bomb.position
	_bomb_to = to
	_arc_m = arc
	_bomb_t = 0.0
	_bomb_total = maxf(seconds, 0.001)


## The bomb's own flights after the word: veering aside, dropping on the traveler, splashing.
func _step_bomb(delta: float) -> void:
	if _bomb_mode == "" or _bomb_mode == "arc":
		return
	_bomb_t += delta
	var u := minf(_bomb_t / _bomb_total, 1.0)
	if _bomb_mode == "splash":
		bomb.scale = Vector3.ONE * lerpf(1.0, float(scene_cfg["bomb"]["splash_scale"]), u)
		if u >= 1.0:
			bomb.visible = false
			_bomb_mode = ""
		return
	_bomb_place(u)
	if u < 1.0:
		return
	if _bomb_mode == "drop":
		_land_on_traveler()
	else:
		_splash()


func _splash() -> void:
	_bomb_mode = "splash"
	_bomb_t = 0.0
	_bomb_total = float(scene_cfg["bomb"]["splash_s"])


## The bomb hits: the red flash, the body's flash and the cost of the miss (_apply_miss).
func _land_on_traveler() -> void:
	bomb.position = _bomb_target()
	_splash()
	_flash_left = float(ui["flash_s"])
	_flash.color.a = float(ui["flash_alpha"])
	body_view.flash(_color(scene_cfg["traveler"]["hit_tint"]), float(scene_cfg["traveler"]["hit_flash_s"]))
	_apply_miss(word)


## What a miss of `entry` costs. A body-part word: 1 heart, then body_state.hit(): every piece it
## took is hidden, a stump caps the part that was hit, with a blood burst and a pool. A gamble:
## its miss_hearts and a blood patch on the body, no piece. Then "-1 ♥" floats up. A fatal part
## makes the traveler dead (its cutscene takes the piece, not the body view here), 0 hearts makes
## it downed (the slump); once nobody is left standing the deer comes (_visual_over). Nothing
## happens once the scene is won or the ending has begun.
func _apply_miss(entry: Dictionary) -> void:
	if entry.is_empty() or state == "won" or is_ending():
		return
	var fx: Dictionary = scene_cfg["body"]["fx"]
	var hearts := 1
	var fatal := false
	if draw.is_gamble(entry):
		hearts = int(entry.get("miss_hearts", 1))
		var patch: MeshInstance3D = body_view.splatter()
		HitFx.blood(self, gore, patch.global_position, float(fx["gamble_blood"]))
	else:
		var result: Dictionary = body.hit(String(entry["part"]))
		hits.append(result)
		fatal = bool(result["dead"])
		var removed: Array = result["removed"]
		if not fatal:
			for r in removed:
				body_view.remove_part(String(r["part"]), String(r["side"]))
			if not removed.is_empty():
				for piece_name in body_view.pieces_for(String(removed[0]["part"]), String(removed[0]["side"])):
					body_view.add_stump(piece_name)
					var at: Vector3 = body_view.joint_world(piece_name)
					HitFx.blood(self, gore, at, float(fx["part_blood"]))
					_add_pool(at)
	var id := GameState.controlled
	GameState.damage_units(id, hearts * GameState.units_per_heart(), String(entry.get("en", "")))
	_say(String(ui["hit_float_text"]), true)
	_stop_repeat()
	if fatal:
		_set_traveler_state(id, DEAD)
		_begin_cutscene(cutscene_for(String(entry["part"])))
	elif GameState.is_downed(id):
		_set_traveler_state(id, DOWNED)
		_begin_slump()


## A small blood pool on the rock under world position `at`.
func _add_pool(at: Vector3) -> void:
	var pool_cfg: Dictionary = scene_cfg["body"]["pool"]
	var disc := CylinderMesh.new()
	disc.top_radius = float(pool_cfg["radius_m"])
	disc.bottom_radius = float(pool_cfg["radius_m"])
	disc.height = float(pool_cfg["height_m"])
	var pool := Traveler.gray_mesh(disc, _color(pool_cfg["color"]))
	pool.name = "BloodPool"
	add_child(pool)
	pool.global_position = Vector3(at.x, traveler.position.y + float(pool_cfg["lift_m"]), traveler.position.z + float(pool_cfg["z_offset_m"]))
	pools.append(pool)


# ---- Down, dead and the deer (D3b) ----

## The travelers this scene plays (solo: the one the player controls). D4 adds the partner.
func _travelers_in_play() -> Array[String]:
	return [GameState.controlled]


func traveler_state(id: String) -> String:
	return String(traveler_states.get(id, UP))


func is_traveler_downed(id: String) -> bool:
	return traveler_state(id) == DOWNED


func is_traveler_dead(id: String) -> bool:
	return traveler_state(id) == DEAD


## Only a downed traveler can be revived (D4); a dead one never.
func can_revive(id: String) -> bool:
	return traveler_state(id) == DOWNED


## True when no traveler in play is still standing.
func nobody_standing() -> bool:
	for id in _travelers_in_play():
		if traveler_state(id) == UP:
			return false
	return true


func _set_traveler_state(id: String, new_state: String) -> void:
	traveler_states[id] = new_state
	traveler_state_changed.emit(id, new_state)


## The cutscene kind the data names for the fatal word of `part` ("" if it names none).
func cutscene_for(part: String) -> String:
	for w in config["words"]:
		if String(w["part"]) == part:
			return String(w.get("cutscene", ""))
	return ""


## The fatal word's cutscene: input and bombs are over, the camera pushes in (cutscene.gd).
func _begin_cutscene(kind: String) -> void:
	var cutscenes: Dictionary = scene_cfg["cutscenes"]
	if not cutscenes["kinds"].has(kind):
		push_error("fatal word with no cutscene kind '%s': slumping instead" % kind)
		_begin_slump()
		return
	var crater_cfg: Dictionary = scene_cfg["crater"]
	cutscene = Cutscene.new(kind, cutscenes, {
		"host": self, "view": body_view, "camera": camera, "camera_pos": _camera_home, "camera_look": _camera_look,
		"anchor": traveler.position, "gore": gore, "rng": rng,
		"crater_center": _vec3(crater_cfg["center"]), "crater_radius": float(crater_cfg["radius"]),
	})
	cutscene_kinds.append(kind)
	state = "cutscene"
	state_left = float(scene_cfg["ending"]["cutscene_hold_s"])
	_refresh()
	cutscene_started.emit(kind)


## A downed traveler's body slumps, alive.
func _begin_slump() -> void:
	body_view.slump()
	state = "slump"
	state_left = body_view.slump_seconds() + float(scene_cfg["ending"]["slump_hold_s"])
	_refresh()


## The cutscene or the slump is over. Nobody left standing (always, in solo): the deer. D4 adds
## the co-op case where the partner still stands and the scene goes on.
func _visual_over() -> void:
	if nobody_standing():
		_begin_deer()


## The ash thickens and the white deer (foraging.monster, the id in disaster.monster) comes.
func _begin_deer() -> void:
	var monster: Dictionary = Content.mountain(GameState.game_id)["foraging"]["monster"]
	if String(monster["id"]) != String(config["monster"]):
		push_error("disaster.monster '%s' is not foraging.monster '%s'" % [config["monster"], monster["id"]])
	var from_pos := camera.position
	var from_look: Vector3 = _camera_look if cutscene == null else cutscene.last_look
	deer_ending = DeerEnding.new(scene_cfg["ending"], monster, {
		"host": self, "view": body_view, "camera": camera, "anchor": traveler.position, "gore": gore,
		"camera_from_pos": from_pos, "camera_from_look": from_look,
		"camera_pos": _camera_home, "camera_look": _camera_look,
	})
	state = "deer"
	_refresh()
	deer_started.emit()


## True from the fatal landing on: a cutscene, a slump or the deer (no pause, no input).
func is_ending() -> bool:
	return state == "cutscene" or state == "slump" or state == "deer"


## True while the bomb is on screen.
func bomb_flying() -> bool:
	return bomb.visible


func _say(text: String, is_hit: bool) -> void:
	last_float = text
	var cfg: Dictionary = scene_cfg["float"].duplicate()
	if is_hit:
		cfg["color"] = cfg["hit_color"]
	FloatLabel.make(self, text, traveler.position + Vector3.UP * float(cfg["height_m"]), cfg)


func _shake() -> void:
	var amp := float(scene_cfg["shake_m"])
	var hz := float(scene_cfg["shake_hz"])
	camera.position = _camera_home + Vector3(sin(_elapsed * hz * TAU), cos(_elapsed * hz * 1.3 * TAU), 0.0) * amp


# ---- The HUD ----

func _build_word_ui() -> void:
	for child in _slots_row.get_children() + _tray_row.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	_blocks.clear()
	_slot_buttons.clear()
	_tile_buttons.clear()
	var slot := 0
	for size in syllable_sizes(letters_word()):
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_slots_row.add_child(column)
		var block := _label(int(ui["block_font_size"]), _color(ui["text_color"]))
		block.custom_minimum_size = _vec2(ui["block_size"])
		block.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		column.add_child(block)
		_blocks.append(block)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(row)
		for k in size:
			var button := _button(int(ui["slot_font_size"]), _vec2(ui["slot_size"]))
			button.pressed.connect(click_slot.bind(slot))
			row.add_child(button)
			_slot_buttons.append(button)
			slot += 1
	for i in tiles.size():
		var tile := _button(int(ui["tile_font_size"]), _vec2(ui["tile_size"]))
		tile.text = tiles[i]
		tile.pressed.connect(click_tile.bind(i))
		_tray_row.add_child(tile)
		_tile_buttons.append(tile)


## The Korean of the word up now.
func letters_word() -> String:
	return String(word.get("ko", ""))


## Letters per syllable block of `ko` (2 or 3: a final is one tile).
static func syllable_sizes(ko: String) -> Array[int]:
	var sizes: Array[int] = []
	for ch in ko:
		var parts := Hangul.decompose(ch)
		if not parts.is_empty():
			sizes.append(3 if parts[2] != "" else 2)
	return sizes


## What a syllable block shows for the letters placed in it so far: one letter alone, two or
## three composed (Hangul.compose), or side by side when they do not make a block.
static func block_text(parts: Array) -> String:
	match parts.size():
		0:
			return ""
		1:
			return String(parts[0])
		2:
			var two := Hangul.compose(parts[0], parts[1])
			return two if two != "" else "".join(PackedStringArray(parts))
	var three := Hangul.compose(parts[0], parts[1], parts[2])
	if three != "":
		return three
	var two := Hangul.compose(parts[0], parts[1])
	return (two + String(parts[2])) if two != "" else "".join(PackedStringArray(parts))


## The block texts now on screen (tests).
func block_texts() -> Array[String]:
	var texts: Array[String] = []
	for block in _blocks:
		texts.append(block.text)
	return texts


func tile_buttons() -> Array[Button]:
	return _tile_buttons


func slot_buttons() -> Array[Button]:
	return _slot_buttons


func win_shown() -> bool:
	return _win_label.visible


func _refresh() -> void:
	var playing := state == "word" or state == "gap"
	_prompt.text = String(word.get("en", "")) if playing else ""
	_prompt.visible = playing
	_bar.visible = playing
	_slots_row.visible = playing
	_tray_row.visible = playing
	_count_label.text = String(ui["count_text"]) % [count, words_to_win()]
	_win_label.visible = state == "won"
	var slot := 0
	var sizes := syllable_sizes(letters_word())
	for b in sizes.size():
		var parts: Array[String] = []
		for k in sizes[b]:
			if slot + k < placed.size():
				parts.append(tiles[placed[slot + k]])
		_blocks[b].text = block_text(parts)
		slot += sizes[b]
	for k in _slot_buttons.size():
		_slot_buttons[k].text = tiles[placed[k]] if k < placed.size() else ""
		_set_style(_slot_buttons[k], _style["slot"])
	for i in _tile_buttons.size():
		var on_cursor := i == cursor and state == "word"
		var key := ("used_cursor" if on_cursor else "used") if used[i] else ("cursor" if on_cursor else "tile")
		_set_style(_tile_buttons[i], _style[key])
		_tile_buttons[i].add_theme_color_override("font_color", _color(ui["used_text_color"] if used[i] else ui["text_color"]))
	_update_bar()


func _update_bar() -> void:
	bar_ratio = clampf(time_left / word_seconds, 0.0, 1.0) if word_seconds > 0.0 else 1.0
	_bar_fill.size.x = _bar.custom_minimum_size.x * bar_ratio


# ---- The pause menu ----

## Esc / Options: opens the pause menu and pauses the tree (the bar, the bomb and the intro stop).
func open_pause_menu() -> bool:
	if restarting or is_ending() or not pause_menu.open(true):
		return false
	_stop_repeat()
	pause_hud.refresh()
	get_tree().paused = true
	return true


func _on_pause_chosen(result: String) -> void:
	if result == "resume" or result == "restart":
		get_tree().paused = false
	if result == "restart":
		_restart()
	elif result == "main_menu":
		GameState.exit_to_main_menu()
	elif result == "desktop":
		GameState.quit_to_desktop()


func _restart() -> void:
	restarting = true
	GameState.restart_scene()
	restarted.emit()
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


# ---- Small builders ----

func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(font_size: int, min_size: Vector2) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE  # Space must not press a focused tile as well
	button.custom_minimum_size = min_size
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", font_size)
	return button


func _set_style(button: Button, style: StyleBoxFlat) -> void:
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state_name, style)


static func _box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(6)
	return box


static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func _color(c: Array, alpha := 1.0) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]), alpha)


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


static func _vec2(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))
