extends Node3D
## The disaster scene: the mountain's `disaster` block (data/mountains/<id>.json) drives
## everything. A rumble intro, then word after word: the English prompt, a time bar, answer slots
## that form syllable blocks as tiles land in them, and a tray of shuffled tiles. A lava bomb
## flies from the crater and lands on the traveler when the time runs out; spelled right in time,
## it veers aside. A miss (wrong word or timeout) lands the bomb: a body-part word costs 1 heart and
## takes the part (the mannequin's pieces vanish, a stump, blood and a pool stay), a gamble costs
## 1 heart and splatters blood (D3a).
##
## D3b: a traveler is "up", "downed" (0 hearts from ordinary hits: the body slumps, alive, revivable
## in co-op) or "dead" (a fatal word missed: never revivable). A fatal word plays the death
## cutscene its data entry names (cutscene.gd: input locked, the camera pushes in); a downing plays
## the slump (no cutscene). Once nobody is left standing (in solo, at once) the ash thickens and the
## white deer eats the traveler (deer_ending.gd), the screen dims and the scene restarts:
## GameState.restart_scene() (the hearts the scene began with) and a reload, which builds a whole
## body again. Esc / Options does nothing from the fatal landing on (solo). The count reaching
## words_to_win wins (D5: the win sequence, below).
##
## D4: one Lane (lane.gd) per traveler. Solo has one lane, the controlled traveler, and plays as it
## always did (7 words); the scene's old single-traveler fields (word, count, tiles, state, ...)
## are that first lane's. Co-op (GameState.two_player, or the launch argument --coop) has two: P1
## (the controlled traveler) at the left of the rim, P2 (the partner) at the right, the camera
## framing both, each with its own body, hearts, word, rolled time, tray, bomb and count, on its own
## half of the screen. Each needs words_to_win.coop words (a gamble counts 2 for its speller); one
## who gets there is safe: no more words or bombs. The scene is won when every traveler who is not
## dead has got there and nobody is downed. A downed traveler gets no words or bombs; the partner
## revives them with the give action (scenes/foraging/revive.gd: 쌍화탕 or 공진단, a channel during
## which the reviver's own bar and bomb keep running and their tray is locked). A fatal miss plays
## that traveler's cutscene while the other lane's bar and bomb freeze.
##
## D4-ii: a downed traveler starts a countdown (downed_countdown_s, a big number over the body; a
## revive cancels it; it waits while the scene is paused and during a cutscene). Reaching 0, or a
## fatal word missed while fatal_kills_partner is on (once its cutscene is over), while the partner
## still stands, runs the partner ending: bombs and words stop for everyone, input is locked, the
## ash thickens, the white deer eats the downed or dead traveler, then turns on the standing one and
## tears them apart limb by limb, the head last (deer_ending.gd), then the death beat and the
## restart. With fatal_kills_partner off the partner plays on after a fatal miss (D4). Nobody
## standing (all downed or dead) is the plain deer, which eats every body. Solo has no countdown.
##
## Keys (solo): p1_left / p1_right (and select_left / select_right, for the arrows) move the tray
## cursor, p1_pick places its tile, tray_back takes back the last placed tile. Co-op: P1 p1_left /
## p1_right / p1_pick / tray_back (A D Space Backspace, pad 0) and give (G, R2); P2 p2_left /
## p2_right / p2_pick / p2_tray_back / p2_give (arrows, Enter, `.`, `,`, pad 1; R2 on its own pad).
## select_* is not used in co-op (it holds both players' keys). A held direction repeats with the
## backpack list's timings. Mouse: a tile places it in its own tray; a placed letter takes it back
## with everything after it. Esc / Options: the pause menu, which pauses everything.
##
## D5: the scene is entered from the animal scene (its exit stores GameState's pending bank for this
## scene's id, disaster.scene_id; _ready calls GameState.begin_scene with it, which applies it:
## hearts, backpack and tools). Launched directly it starts as before. The eruption has phases
## (eruption.gd; scene.eruption): the sky, ash, crater glow, ash density and camera shake follow the
## share of words done, blended over blend_s (look only: no timing changes). The win (win_sequence.gd;
## scene.win) stops the bombs, settles the look over settle_s, glints a key on the rock, takes it
## into the backpack (hotel_key, not droppable), stores the pending bank for disaster.next_id and
## fades to black (the hold line "next: ... (not built)" when no scene is mapped). Restart from the
## hold throws the bank away. Audio: the music is the Music autoload's "disaster" playlist (it fades out
## at a death and when the win starts to settle); the hiss of a death cutscene is on the SFX bus.
##
## K0a: in co-op one traveler's death no longer kills the other (data: fatal_kills_partner and
## countdown_kills_partner, both false). A fatal word's cutscene leaves the body lying at the rim; a
## downed countdown that runs out bleeds the traveler out (the slumped body stays, a revive channel
## on them is cancelled, the elixir is kept). Either way that traveler is dead for good
## (death_cause: the fatal part's key, or "bleed_out") and the partner plays on. The deer comes only
## when nobody is left standing (all dead or downed), at once. With a flag on, the old D4-ii partner
## ending runs for that trigger.
##
## Launch arguments (after --): --seed=N, --difficulty=easy|so_so|hard, --coop, --debug-kit (in
## co-op: the elixirs in scene.coop.debug_items), --debug-hearts=N (each traveler starts the scene
## with N full hearts).

const BodyState := preload("res://scenes/disaster/body_state.gd")
const WordDraw := preload("res://scenes/disaster/word_draw.gd")
const Timing := preload("res://scenes/disaster/timing.gd")
const Tray := preload("res://scenes/disaster/tray.gd")
const BodyView := preload("res://scenes/disaster/body_view.gd")
const Cutscene := preload("res://scenes/disaster/cutscene.gd")
const DeerEnding := preload("res://scenes/disaster/deer_ending.gd")
const Lane := preload("res://scenes/disaster/lane.gd")
const Eruption := preload("res://scenes/disaster/eruption.gd")
const WinSequence := preload("res://scenes/disaster/win_sequence.gd")
const KeyProp := preload("res://scenes/disaster/key_prop.gd")
const EndingHud := preload("res://scenes/foraging/ending_hud.gd")
const Traveler := preload("res://scenes/foraging/traveler.gd")
const HeartsHud := preload("res://scenes/foraging/hearts_hud.gd")
const HitFx := preload("res://scenes/foraging/hit_fx.gd")
const PauseMenu := preload("res://scenes/foraging/pause_menu.gd")
const PauseMenuHud := preload("res://scenes/foraging/pause_menu_hud.gd")
const FloatLabel := preload("res://scenes/foraging/float_label.gd")
const Revive := preload("res://scenes/foraging/revive.gd")
const Crossing := preload("res://scenes/animals/crossing.gd")
const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

const DIFFICULTY_ARG := "--difficulty="
const COOP_ARG_DEFAULT := "--coop"  ## used when the data does not name one
const DEBUG_KIT_ARG_DEFAULT := "--debug-kit"  ## likewise
const BLEED_OUT := "bleed_out"  ## a lane's death_cause when its downed countdown ran out
const DEBUG_HEARTS_ARG := "--debug-hearts="
const DEBUG_CARRY_ARG := "--debug-carry"  ## K0b: the black hold screen lists what each traveler carries out
const UP := "up"  ## a traveler's state: standing,
const DOWNED := "downed"  ## 0 hearts from ordinary hits: slumped, alive, revivable (co-op),
const DEAD := "dead"  ## a fatal word missed: never revivable
const DIRECTIONS := {"left": ["p1_left", "select_left"], "right": ["p1_right", "select_right"]}  ## solo

signal word_started(entry: Dictionary)
signal word_resolved(entry: Dictionary, result: String)  ## result: "correct", "wrong" or "timeout"
signal won
signal traveler_state_changed(id: String, state: String)  ## "up", "downed" or "dead"
signal cutscene_started(kind: String)
signal deer_started  ## the ash thickens: the white deer is coming
signal death_beat_started  ## the deer has eaten: the screen dims
signal restarted
signal partner_ending_started(victim_id: String, live_id: String)  ## D4-ii: the deer will tear `live_id` apart
signal key_shown  ## D5: the key glints on the rock
signal key_taken  ## D5: the key is in the backpack
signal win_fade_started  ## D5: the screen starts to go black; the bank is stored
signal win_handoff(target_id: String, path: String)  ## D5: black; the next scene (`path`) is about to load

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
var coop_cfg: Dictionary = {}  ## scene.coop
var rng := RandomNumberGenerator.new()
var seed_used := 0
var difficulty := "so_so"
var draw: RefCounted
var timing: RefCounted
var tray: RefCounted
var hearts_hud: CanvasLayer
var gore: Dictionary = {}  ## foraging.gore_placeholder, for hit_fx.blood
var camera: Camera3D
var pause_menu
var pause_hud: CanvasLayer
var restarting := false

## True in co-op: two lanes. `mode` is the words_to_win key, "solo" or "coop".
var coop := false
var mode := "solo"
## One lane per traveler in play (solo: the controlled one). The first is P1.
var lanes: Array[Lane] = []
## Revives (co-op only): scenes/foraging/revive.gd, one channel at a time.
var revive: RefCounted
var revive_lane: Lane  ## whose half of the screen shows the revive note

## "intro", "play" (the lanes run), "won" or "deer" (the ash, the white deer, the dim).
var _phase := "intro"
var _intro_left := 0.0
## Each traveler in play: UP, DOWNED or DEAD.
var traveler_states: Dictionary = {}
var deer_ending: RefCounted
## D4-ii: "" (no ending yet), "deer" (the deer eats the body or bodies) or "partner" (it then tears
## the standing traveler apart); who was eaten first and who stood.
var ending_kind := ""
var partner_victim := ""
var partner_live := ""
var cutscene_kinds: Array[String] = []  ## every cutscene started, in order
var _lane_ui: Dictionary = {}  ## scene.ui, with scene.coop.ui over it in co-op

var _elapsed := 0.0
var _camera_home := Vector3.ZERO
var _camera_look := Vector3.ZERO
var _look_now := Vector3.ZERO  ## where the camera looks now (a cutscene moves it)
var _camera_back: Dictionary = {}  ## co-op: the camera easing home after a cutscene
var _repeat_delay := 0.35
var _repeat_interval := 0.1

var _style := {}

# ---- D5: the eruption, the win and the audio ----
var eruption: RefCounted  ## Eruption: the phases and the look now
var win_cfg: Dictionary = {}  ## scene.win
var win: RefCounted  ## WinSequence, once the scene is won
var key_node: Node3D  ## the glinting key (null before and after it)
var key_given := 0  ## how many hotel keys the win has put in the backpack
var ending_hud: CanvasLayer  ## the black of the fade (foraging's EndingHud)
var win_state := ""  ## "" | "settle" | "glint" | "wait" | "fade" | "hold" | "handed_off"
var debug_carry := OS.get_cmdline_user_args().has(DEBUG_CARRY_ARG)  ## --debug-carry (off by default)
var ash: GPUParticles3D
var sky_environment: Environment
var _ash_material: StandardMaterial3D
var _crater_material: StandardMaterial3D
var _glow_light: OmniLight3D
var _crater_energy := 1.0  ## crater.emission_energy and light_energy: what glow 1.0 means
var _crater_light_energy := 1.0
var _last_progress := 0.0

# ---- The first lane's fields (solo, and the older tests) ----

var word: Dictionary:
	get: return lanes[0].word
	set(value): lanes[0].word = value
var word_seconds: float:
	get: return lanes[0].word_seconds
	set(value): lanes[0].word_seconds = value
var time_left: float:
	get: return lanes[0].time_left
	set(value): lanes[0].time_left = value
var letters: Array[String]:
	get: return lanes[0].letters
	set(value): lanes[0].letters = value
var tiles: Array[String]:
	get: return lanes[0].tiles
	set(value): lanes[0].tiles = value
var used: Array[bool]:
	get: return lanes[0].used
	set(value): lanes[0].used = value
var placed: Array[int]:
	get: return lanes[0].placed
	set(value): lanes[0].placed = value
var cursor: int:
	get: return lanes[0].cursor
	set(value): lanes[0].cursor = value
var count: int:
	get: return lanes[0].count
	set(value): lanes[0].count = value
var last_result: String:
	get: return lanes[0].last_result
	set(value): lanes[0].last_result = value
var last_float: String:
	get: return lanes[0].last_float
	set(value): lanes[0].last_float = value
var hits: Array:
	get: return lanes[0].hits
	set(value): lanes[0].hits = value
var bar_ratio: float:
	get: return lanes[0].bar_ratio
	set(value): lanes[0].bar_ratio = value
var bomb_launches: int:
	get: return lanes[0].bomb_launches
	set(value): lanes[0].bomb_launches = value
var pools: Array[MeshInstance3D]:
	get: return lanes[0].pools
	set(value): lanes[0].pools = value
var body: RefCounted:
	get: return lanes[0].body
	set(value): lanes[0].body = value
var traveler: Node3D:
	get: return lanes[0].traveler
	set(value): lanes[0].traveler = value
var body_view: Node3D:
	get: return lanes[0].body_view
	set(value): lanes[0].body_view = value
var bomb: MeshInstance3D:
	get: return lanes[0].bomb
	set(value): lanes[0].bomb = value
var cutscene: RefCounted:
	get: return lanes[0].cutscene
	set(value): lanes[0].cutscene = value
var _prompt: Label:
	get: return lanes[0].prompt
var _bar: Control:
	get: return lanes[0].bar
var _bar_fill: ColorRect:
	get: return lanes[0].bar_fill
var _count_label: Label:
	get: return lanes[0].count_label
var _slots_row: Container:
	get: return lanes[0].slots_row
var _tray_row: Container:
	get: return lanes[0].tray_row
var _flash: ColorRect:
	get: return lanes[0].flash

## Solo: what the scene is doing, "intro", "word", "gap", "won", "cutscene" (a death cutscene),
## "slump" (a downed body), "deer". Co-op: "intro", "play", "won" or "deer" (each lane has its own
## phase).
var state: String:
	get: return _state_name()
## Solo: the seconds left in the intro, the hold after a cutscene or a slump (the first lane's).
var state_left: float:
	get: return _intro_left if _phase == "intro" else lanes[0].hold_left
	set(value):
		if _phase == "intro":
			_intro_left = value
		else:
			lanes[0].hold_left = value


func _state_name() -> String:
	if coop or _phase == "won" or _phase == "deer":
		return _phase
	return "intro" if lanes[0].phase == "wait" else lanes[0].phase


func _ready() -> void:
	var mountain := Content.mountain(GameState.game_id)
	config = mountain.get("disaster", {}).duplicate()
	config.merge(config_override, true)
	gore = mountain["foraging"]["gore_placeholder"]
	scene_cfg = config["scene"]
	ui = scene_cfg["ui"]
	coop_cfg = scene_cfg.get("coop", {})
	var backpack_ui: Dictionary = mountain.get("foraging", {}).get("backpack_hud", {})
	_repeat_delay = float(backpack_ui.get("repeat_delay", _repeat_delay))
	_repeat_interval = float(backpack_ui.get("repeat_interval", _repeat_interval))
	if GameState.heart_units.is_empty():  # launched with no hike running
		GameState.new_hike()
	coop = _choose_coop()
	mode = "coop" if coop else "solo"
	_lane_ui = ui.duplicate()
	if coop:
		_lane_ui.merge(coop_cfg["ui"], true)
	GameState.clear_carried()  # the eruption always starts with whole, living travelers
	GameState.begin_scene(String(config["scene_id"]))  # applies the bank the animal scene's exit stored for this id
	var debug_items := coop and _grant_debug_items()
	var debug_hearts := _grant_debug_hearts()
	if debug_items or debug_hearts:
		GameState.begin_scene(String(config["scene_id"]))  # again, so the scene-start snapshot (a restart) holds them
	win_cfg = scene_cfg["win"]
	eruption = Eruption.new(scene_cfg["eruption"])
	_choose_seed()
	difficulty = _choose_difficulty()
	draw = WordDraw.new(config, rng)
	timing = Timing.new(config, rng)
	tray = Tray.new(config, rng)
	_build_world()
	_build_ash()
	Music.play_playlist("disaster")
	_build_ui()
	ending_hud = EndingHud.new()
	add_child(ending_hud)
	ending_hud.setup(win_cfg)
	hearts_hud = HeartsHud.new()
	add_child(hearts_hud)
	hearts_hud.setup(mountain["foraging"]["hearts_hud"])
	if coop:
		hearts_hud.place_top_center(float(coop_cfg["hearts_top_px"]))
		var revive_cfg: Dictionary = Content.rules["revive"].duplicate()
		revive_cfg.merge(coop_cfg["revive"], true)
		revive = Revive.new(revive_cfg)
	pause_menu = PauseMenu.new()
	pause_hud = PauseMenuHud.new()
	add_child(pause_hud)
	pause_hud.setup(pause_menu, mountain["foraging"]["pause_menu"])
	pause_hud.chosen.connect(_on_pause_chosen)
	for lane in lanes:
		traveler_states[lane.id] = UP
	_phase = "intro"
	_intro_left = float(scene_cfg["intro_s"])
	_apply_look()
	_refresh()


func _process(delta: float) -> void:
	if not manual_step:
		step(delta)


## Advances the scene by `delta` seconds (the intro, every lane's bar, bomb and gap, the revive
## channel, the flash and a held direction). Nothing moves while the tree is paused: _process does
## not run then. While a lane plays its death cutscene the other lane's bar, bomb and gap wait.
func step(delta: float) -> void:
	_elapsed += delta
	var playing := _phase == "play"
	match _phase:
		"intro":
			_intro_left -= delta
			if _intro_left <= 0.0:
				_phase = "play"
				for lane in lanes:
					_start_word(lane)
		"deer":
			for event in deer_ending.tick(delta):
				if event == "beat":
					death_beat_started.emit()
				elif event == "restart":
					_restart()
				elif event == "dead" and partner_live != "":
					_set_traveler_state(partner_live, DEAD)
		"won":
			_step_win(delta)
	if _phase == "intro" or _phase == "play":
		eruption.update(eruption_progress(), delta)
	if playing:
		_step_revive(delta)
		_step_countdowns(delta)
		_step_camera_back(delta)
	elif _phase == "won":
		_step_camera_back(delta)  # co-op: the camera comes home from a cutscene before the key glints
	for lane in lanes:
		var frozen := _frozen(lane)
		if playing and not frozen:
			_step_lane(lane, delta)
		lane.body_view.advance(delta)
		if not frozen:
			_step_bomb(lane, delta)
		if lane.flash_left > 0.0:
			lane.flash_left = maxf(lane.flash_left - delta, 0.0)
			lane.flash.color.a = float(ui["flash_alpha"]) * lane.flash_left / float(ui["flash_s"])
		_advance_repeat(lane, delta)
		_update_bar(lane)
		_update_extras(lane)
	_apply_look()
	if _shake_allowed():
		_shake()


## One lane's phase: the bar running down, the gap, the cutscene, the slump.
func _step_lane(lane: Lane, delta: float) -> void:
	match lane.phase:
		"word":
			lane.time_left = maxf(lane.time_left - delta, 0.0)
			if lane.time_left <= 0.0:
				_bomb_place(lane, 1.0)
				_resolve(lane, "timeout")
			else:
				_bomb_place(lane, 1.0 - lane.time_left / lane.word_seconds)
		"gap":
			lane.hold_left -= delta
			if lane.hold_left <= 0.0:
				_start_word(lane)
		"cutscene":
			if not lane.cutscene.is_done:
				lane.cutscene.tick(delta)
				_look_now = lane.cutscene.last_look
			else:
				lane.hold_left -= delta  # the hold after it
				if lane.hold_left <= 0.0:
					_visual_over(lane)
		"slump":
			lane.hold_left -= delta
			if lane.hold_left <= 0.0:
				_visual_over(lane)


## True while another lane plays its death cutscene: this lane's bar, bomb and gap wait.
func _frozen(lane: Lane) -> bool:
	if lane.phase == "cutscene":
		return false
	for other in lanes:
		if other != lane and other.phase == "cutscene":
			return true
	return false


func is_frozen(lane: Lane = null) -> bool:
	return _frozen(_l(lane))


# ---- Setup ----

## Co-op when GameState.two_player is set, or the launch argument is given (which sets it).
func _choose_coop(args: PackedStringArray = OS.get_cmdline_user_args()) -> bool:
	if args.has(String(coop_cfg.get("launch_arg", COOP_ARG_DEFAULT))):
		GameState.two_player = true
	return GameState.two_player


## Launched with the debug-kit argument (--debug-kit) in co-op and no healing item in the backpack:
## hands out scene.coop.debug_items, so a revive can be tried (--coop alone gives nothing). _ready
## re-takes the scene-start snapshot after it, so a restart keeps them. True if it gave them.
func _grant_debug_items(args: PackedStringArray = OS.get_cmdline_user_args()) -> bool:
	if not args.has(String(coop_cfg.get("debug_kit_arg", DEBUG_KIT_ARG_DEFAULT))) or Revive.next_item() != "":
		return false
	var items: Dictionary = coop_cfg["debug_items"]
	for item in items:
		GameState.inventory.add(String(item), int(items[item]))
	return true


## --debug-hearts=N: every traveler starts the scene with N full hearts (1..max hearts). _ready
## re-takes the scene-start snapshot after it, so a restart keeps them. True if it set them.
func _grant_debug_hearts(args: PackedStringArray = OS.get_cmdline_user_args()) -> bool:
	for arg in args:
		if not arg.begins_with(DEBUG_HEARTS_ARG):
			continue
		var value := arg.substr(DEBUG_HEARTS_ARG.length())
		if not value.is_valid_int() or int(value) < 1 or int(value) > GameState.max_hearts():
			push_error("--debug-hearts=%s ignored: use a whole number from 1 to %d" % [value, GameState.max_hearts()])
			return false
		for id in GameState.TRAVELERS:
			GameState.heart_units[id] = int(value) * GameState.units_per_heart()
		return true
	return false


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
	sky_environment = Environment.new()
	sky_environment.background_mode = Environment.BG_COLOR
	sky_environment.background_color = eruption.look["sky"]
	sky_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky_environment.ambient_light_color = _color(scene_cfg["ambient_color"])
	sky_environment.ambient_light_energy = float(scene_cfg["ambient_energy"])
	var world := WorldEnvironment.new()
	world.environment = sky_environment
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
	_crater_material = _glow(_color(crater_cfg["color"]), float(crater_cfg["emission_energy"]))
	crater.material_override = _crater_material
	crater.position = _vec3(crater_cfg["center"])
	add_child(crater)
	var glow := OmniLight3D.new()
	glow.light_color = _color(crater_cfg["color"])
	glow.light_energy = float(crater_cfg["light_energy"])
	glow.omni_range = float(crater_cfg["light_range_m"])
	glow.position = crater.position + Vector3.UP * float(crater_cfg["light_height_m"])
	add_child(glow)
	_glow_light = glow
	_crater_energy = float(crater_cfg["emission_energy"])
	_crater_light_energy = float(crater_cfg["light_energy"])
	var ids: Array[String] = [GameState.controlled]
	if coop:
		ids.append(GameState.partner_of(GameState.controlled))
	for i in ids.size():
		lanes.append(_make_lane(ids[i], i))
	var cam_cfg: Dictionary = coop_cfg["camera"] if coop else scene_cfg["camera"]
	camera = Camera3D.new()
	camera.fov = float(cam_cfg["fov"])
	add_child(camera)
	camera.look_at_from_position(_vec3(cam_cfg["position"]), _vec3(cam_cfg["look_at"]))
	camera.current = true
	_camera_home = camera.position
	_camera_look = _vec3(cam_cfg["look_at"])
	_look_now = _camera_look


## The lane of traveler `id`: its body, its mannequin on the rim (P1 left, P2 right in co-op) and
## its bomb.
func _make_lane(id: String, index: int) -> Lane:
	var lane := Lane.new()
	lane.id = id
	lane.index = index
	lane.side = (-1.0 if index == 0 else 1.0) if coop else 1.0
	lane.body = BodyState.new(config, rng)
	var traveler_cfg: Dictionary = scene_cfg["traveler"]
	var color := _color(traveler_cfg["colors"][id])
	lane.traveler = Traveler.new()
	lane.traveler.setup(id, color)
	add_child(lane.traveler)
	var offset := Vector3(lane.side * float(coop_cfg["spacing_m"]), 0.0, 0.0) if coop else Vector3.ZERO
	lane.traveler.position = _vec3(traveler_cfg["position"]) + offset
	lane.traveler.rotation_degrees.y = 180.0  # the nose box (-z) faces the camera
	lane.traveler.get_node("Pivot").visible = false  # the capsule: the mannequin replaces it
	lane.body_view = BodyView.new()
	lane.body_view.setup(scene_cfg["body"], color)
	lane.traveler.add_child(lane.body_view)
	var bomb_cfg: Dictionary = scene_cfg["bomb"]
	var sphere := SphereMesh.new()
	sphere.radius = float(bomb_cfg["radius_m"])
	sphere.height = 2.0 * float(bomb_cfg["radius_m"])
	lane.bomb = MeshInstance3D.new()
	lane.bomb.name = "LavaBomb" if index == 0 else "LavaBomb%d" % (index + 1)
	lane.bomb.mesh = sphere
	lane.bomb.material_override = _glow(_color(bomb_cfg["color"]), float(bomb_cfg["emission_energy"]))
	lane.bomb.visible = false
	add_child(lane.bomb)
	lane.directions = DIRECTIONS if not coop else {"left": ["p%d_left" % (index + 1)], "right": ["p%d_right" % (index + 1)]}
	return lane


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DisasterHud"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	for lane in lanes:
		_build_lane_ui(lane, root)
	_style["tile"] = _box(_color(ui["tile_color"]), Color.TRANSPARENT, 0)
	_style["cursor"] = _box(_color(ui["tile_color"]), _color(ui["cursor_color"]), int(ui["cursor_border_px"]))
	_style["used"] = _box(_color(ui["tile_used_color"]), Color.TRANSPARENT, 0)
	_style["used_cursor"] = _box(_color(ui["tile_used_color"]), _color(ui["cursor_color"]), int(ui["cursor_border_px"]))
	_style["slot"] = _box(_color(ui["slot_color"]), Color.TRANSPARENT, 0)


## A lane's part of the screen: all of it in solo, its half in co-op. The prompt, bar and count at
## the top; the slots and the tray at the bottom.
func _build_lane_ui(lane: Lane, root: Control) -> void:
	var u := _lane_ui
	lane.panel = Control.new()
	lane.panel.name = "Lane%d" % (lane.index + 1)
	lane.panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(lane.panel)
	if coop:
		# (the far sides first: an anchor is held at the opposite one while that is still 0)
		lane.panel.set_anchor_and_offset(SIDE_RIGHT, 0.5 * (lane.index + 1), 0.0)
		lane.panel.set_anchor_and_offset(SIDE_LEFT, 0.5 * lane.index, 0.0)
		lane.panel.set_anchor_and_offset(SIDE_BOTTOM, 1.0, 0.0)
		lane.panel.set_anchor_and_offset(SIDE_TOP, 0.0, 0.0)
	else:
		lane.panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lane.flash = ColorRect.new()
	lane.flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lane.flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.flash.color = _color(u["flash_color"], 0.0)
	lane.panel.add_child(lane.flash)
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = float(u["prompt_top_px"])
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.panel.add_child(top)
	if coop:
		lane.name_label = _label(int(u["name_font_size"]), _color(traveler_color_of(lane.id)))
		lane.name_label.text = String(coop_cfg["texts"]["name"]) % [lane.index + 1, lane.id.capitalize()]
		top.add_child(lane.name_label)
	lane.prompt = _label(int(u["prompt_font_size"]), _color(u["prompt_color"]))
	top.add_child(lane.prompt)
	var bar_size := _vec2(u["bar_size"])
	lane.bar = Control.new()
	lane.bar.custom_minimum_size = bar_size
	lane.bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lane.bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(lane.bar)
	var bar_back := ColorRect.new()
	bar_back.color = _color(u["bar_back_color"])
	bar_back.size = bar_size
	bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.bar.add_child(bar_back)
	lane.bar_fill = ColorRect.new()
	lane.bar_fill.color = _color(u["bar_color"])
	lane.bar_fill.size = bar_size
	lane.bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.bar.add_child(lane.bar_fill)
	lane.count_label = _label(int(u["count_font_size"]), _color(u["text_color"]))
	top.add_child(lane.count_label)
	if coop:
		var revive_size := Vector2(bar_size.x, maxf(bar_size.y * 0.6, 6.0))
		lane.revive_bar = Control.new()
		lane.revive_bar.custom_minimum_size = revive_size
		lane.revive_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		lane.revive_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lane.revive_bar.visible = false
		top.add_child(lane.revive_bar)
		var revive_back := ColorRect.new()
		revive_back.color = _color(u["bar_back_color"])
		revive_back.size = revive_size
		revive_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lane.revive_bar.add_child(revive_back)
		lane.revive_fill = ColorRect.new()
		lane.revive_fill.color = _color(u["revive_bar_color"])
		lane.revive_fill.size = Vector2(0.0, revive_size.y)
		lane.revive_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lane.revive_bar.add_child(lane.revive_fill)
		lane.note_label = _label(int(u["note_font_size"]), _color(u["note_color"]))
		lane.note_label.visible = false
		top.add_child(lane.note_label)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -float(u["bottom_px"])
	bottom.add_theme_constant_override("separation", int(u["row_gap_px"]))
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.panel.add_child(bottom)
	lane.slots_row = HBoxContainer.new()
	(lane.slots_row as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	lane.slots_row.add_theme_constant_override("separation", int(u["tile_gap_px"]))
	lane.slots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(lane.slots_row)
	if coop:  # a long word's tray wraps inside the half
		var flow := HFlowContainer.new()
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
		flow.add_theme_constant_override("h_separation", int(u["tile_gap_px"]))
		flow.add_theme_constant_override("v_separation", int(u["tile_gap_px"]))
		lane.tray_row = flow
	else:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", int(u["tile_gap_px"]))
		lane.tray_row = row
	lane.tray_row.name = "Tray"
	lane.tray_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(lane.tray_row)


func traveler_color_of(id: String) -> Array:
	return scene_cfg["traveler"]["colors"][id]


# ---- Lanes ----

## `lane`, or the first one when null (what the solo scene and the older tests mean).
func _l(lane: Lane) -> Lane:
	return lane if lane != null else lanes[0]


func lane_of(id: String) -> Lane:
	for lane in lanes:
		if lane.id == id:
			return lane
	return null


func other_lane(lane: Lane) -> Lane:
	for other in lanes:
		if other != lane:
			return other
	return null


# ---- The word loop ----

func _start_word(lane: Lane) -> void:
	lane.word = draw.next_word(lane.body, lane.last_word)
	lane.last_word = lane.word
	lane.word_seconds = timing.roll(lane.word, difficulty)
	lane.time_left = lane.word_seconds
	var built: Dictionary = tray.build(lane.word)
	lane.letters.assign(built["letters"])
	lane.tiles.assign(built["tiles"])
	lane.used.clear()
	lane.used.resize(lane.tiles.size())
	lane.used.fill(false)
	lane.placed.clear()
	lane.cursor = 0
	lane.last_result = ""
	_launch_bomb(lane)
	lane.phase = "word"
	_build_word_ui(lane)
	_refresh_lane(lane)
	word_started.emit(lane.word)


## The word is over: "correct", "wrong" (every slot filled, not the word) or "timeout". A traveler
## who now has words_to_win is done (co-op: safe; solo: the scene is won).
func _resolve(lane: Lane, result: String) -> void:
	lane.last_result = result
	var correct := result == "correct"
	var gained: int = draw.count_for(lane.word, correct)
	lane.count += gained
	if correct:
		_say(String(ui["plus_text"]) % gained, false, lane)
		var bomb_cfg: Dictionary = scene_cfg["bomb"]
		var veer := _vec3(bomb_cfg["veer_to"])
		veer.x *= lane.side
		_bomb_go(lane, "veer", veer, float(bomb_cfg["veer_s"]), float(bomb_cfg["veer_arc_m"]))
	elif result != "timeout":
		_bomb_go(lane, "drop", _bomb_target(lane), float(scene_cfg["bomb"]["miss_drop_s"]), 0.0)
	_stop_repeat(lane)
	if draw.is_done(lane.count, mode):
		lane.phase = "done"
		if coop:
			_refresh_lane(lane)
			word_resolved.emit(lane.word, result)
			_check_win()
		else:
			_set_won()
			_refresh()
			word_resolved.emit(lane.word, result)
			won.emit()
		return
	lane.phase = "gap"
	lane.hold_left = float(scene_cfg["gap_s"])
	_refresh_lane(lane)
	if result == "timeout":
		_land_on_traveler(lane)  # at once; a wrong word lands when its bomb has dropped (_step_bomb)
	word_resolved.emit(lane.word, result)


func is_won() -> bool:
	return _phase == "won"


func words_to_win() -> int:
	return draw.words_to_win(mode)


## Co-op: true when every traveler who is not dead has words_to_win and nobody is downed (a dead
## traveler is left out); false while a cutscene or slump is still playing, and when everybody is dead.
func win_condition_met() -> bool:
	var any_left := false
	for lane in lanes:
		match traveler_state(lane.id):
			DEAD:
				continue
			DOWNED:
				return false
		if lane.phase == "cutscene" or lane.phase == "slump" or not draw.is_done(lane.count, mode):
			return false
		any_left = true
	return any_left


func _check_win() -> void:
	if _phase == "play" and win_condition_met():
		_set_won()
		_refresh()
		won.emit()


# ---- Tray input (the keys and the mouse end up here) ----

## A tray key: "left", "right", "place" or "back". Only while a word is up (the reviver's tiles are
## locked, but not the cursor).
func press(action: String, lane: Lane = null) -> void:
	lane = _l(lane)
	if lane.phase != "word":
		return
	match action:
		"left", "right":
			lane.cursor = _next_free(lane, lane.cursor, -1 if action == "left" else 1)
			_refresh_lane(lane)
		"place":
			if place_tile(lane.cursor, lane):
				if lane.used[lane.cursor] and lane.phase == "word":
					lane.cursor = _next_free(lane, lane.cursor, 1)
				_refresh_lane(lane)
		"back":
			take_back_last(lane)


## True while this lane's traveler is reviving the partner: their tiles are locked.
func is_reviving(lane: Lane = null) -> bool:
	lane = _l(lane)
	return revive != null and revive.is_channeling() and revive.rescuer == lane.id


## Puts tray tile `index` in the next empty slot. False if it cannot go (used, no word, full,
## the lane is reviving). The last slot filled checks the word at once.
func place_tile(index: int, lane: Lane = null) -> bool:
	lane = _l(lane)
	if lane.phase != "word" or is_reviving(lane) or index < 0 or index >= lane.tiles.size() or lane.used[index] or lane.placed.size() >= lane.letters.size():
		return false
	lane.used[index] = true
	lane.placed.append(index)
	if lane.placed.size() == lane.letters.size():
		var spelled: Array[String] = []
		for i in lane.placed:
			spelled.append(lane.tiles[i])
		_resolve(lane, "correct" if spelled == lane.letters else "wrong")
	else:
		_refresh_lane(lane)
	return true


## Takes back the last placed tile. False if none.
func take_back_last(lane: Lane = null) -> bool:
	lane = _l(lane)
	if lane.phase != "word" or is_reviving(lane) or lane.placed.is_empty():
		return false
	lane.used[lane.placed.pop_back()] = false
	_refresh_lane(lane)
	return true


## Takes back the tile in slot `slot` and every tile after it. False if that slot is empty.
func take_back_from(slot: int, lane: Lane = null) -> bool:
	lane = _l(lane)
	if lane.phase != "word" or is_reviving(lane) or slot < 0 or slot >= lane.placed.size():
		return false
	while lane.placed.size() > slot:
		lane.used[lane.placed.pop_back()] = false
	_refresh_lane(lane)
	return true


## The mouse on tray tile `index` (of `lane`'s tray).
func click_tile(index: int, lane: Lane = null) -> void:
	place_tile(index, lane)


## The mouse on answer slot `slot` (of `lane`'s answer).
func click_slot(slot: int, lane: Lane = null) -> void:
	take_back_from(slot, lane)


## The next unused tile from `from` in direction `step` (wrapping); `from` itself if all are used.
func _next_free(lane: Lane, from: int, step: int) -> int:
	var n := lane.tiles.size()
	for k in range(1, n + 1):
		var i := posmod(from + step * k, n)
		if not lane.used[i]:
			return i
	return from


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		open_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if coop:
		_coop_input(event)
		return
	var action := tray_action(event)
	if action == "":
		return
	get_viewport().set_input_as_handled()
	press(action)
	if DIRECTIONS.has(action):
		_start_repeat(lanes[0], action)


## Co-op: each player's own actions reach their own lane only (select_* is not used: it holds both
## players' keys). The give action: G and R2 of pad 0 are P1's, R2 of pad 1 and `p2_give` P2's.
func _coop_input(event: InputEvent) -> void:
	for lane in lanes:
		var action := coop_action(event, lane)
		if action == "":
			continue
		get_viewport().set_input_as_handled()
		press(action, lane)
		if action == "left" or action == "right":
			_start_repeat(lane, action)
		return
	var giver := give_lane(event)
	if giver != null:
		get_viewport().set_input_as_handled()
		press_give(giver)


## The tray action of `lane`'s player that `event` presses: "left", "right", "place", "back" or "".
func coop_action(event: InputEvent, lane: Lane) -> String:
	var p := "p%d_" % (lane.index + 1)
	if InputPrompts.pressed(event, p + "left"):
		return "left"
	if InputPrompts.pressed(event, p + "right"):
		return "right"
	if event.is_action_pressed(p + "pick"):
		return "place"
	if event.is_action_pressed("tray_back" if lane.index == 0 else "p2_tray_back"):
		return "back"
	return ""


## The lane whose player `event` gives with: G is P1's, `p2_give` P2's; an R2 pull belongs to the
## player whose pad it came from (pad 1 is P2's, any other P1's). Null if it is no give.
func give_lane(event: InputEvent) -> Lane:
	if lanes.size() < 2:
		return null
	if event is InputEventKey:
		if event.is_action_pressed("p2_give"):
			return lanes[1]
		if event.is_action_pressed("give"):
			return lanes[0]
	elif event is InputEventJoypadMotion and InputPrompts.pressed(event, "give"):
		return lanes[1] if event.device == 1 else lanes[0]
	return null


## The tray action `event` presses in solo: "left", "right", "place", "back" or "".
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


func _start_repeat(lane: Lane, action: String) -> void:
	lane.hold = {"action": action}
	lane.hold_repeat_left = _repeat_delay


## A held direction steps again after the backpack list's repeat_delay, then every repeat_interval;
## it ends when none of its actions is held.
func _advance_repeat(lane: Lane, delta: float) -> void:
	if lane.hold.is_empty():
		return
	var held := false
	for name in lane.directions[lane.hold["action"]]:
		held = held or Input.is_action_pressed(name)
	if not held or lane.phase != "word":
		_stop_repeat(lane)
		return
	lane.hold_repeat_left -= delta
	if lane.hold_repeat_left > 0.00001:
		return
	lane.hold_repeat_left = maxf(lane.hold_repeat_left + _repeat_interval, 0.0)
	press(lane.hold["action"], lane)


func _stop_repeat(lane: Lane) -> void:
	lane.hold = {}


func repeating(lane: Lane = null) -> bool:
	return not _l(lane).hold.is_empty()


# ---- The lava bomb ----

func _bomb_target(lane: Lane = null) -> Vector3:
	lane = _l(lane)
	return lane.traveler.position + Vector3.UP * float(scene_cfg["bomb"]["target_height_m"])


func _launch_bomb(lane: Lane) -> void:
	lane.bomb_launches += 1
	lane.bomb.visible = true
	lane.bomb.scale = Vector3.ONE
	lane.bomb_mode = "arc"
	lane.bomb_from = _vec3(scene_cfg["bomb"]["from"])
	lane.bomb_to = _bomb_target(lane)
	lane.arc_m = float(scene_cfg["bomb"]["arc_height_m"])
	_bomb_place(lane, 0.0)


## Puts the lane's bomb at `u` (0..1) along its flight.
func _bomb_place(lane: Lane, u: float) -> void:
	lane.bomb.position = lane.bomb_from.lerp(lane.bomb_to, u) + Vector3.UP * lane.arc_m * 4.0 * u * (1.0 - u)


func _bomb_go(lane: Lane, bomb_mode: String, to: Vector3, seconds: float, arc: float) -> void:
	lane.bomb_mode = bomb_mode
	lane.bomb_from = lane.bomb.position
	lane.bomb_to = to
	lane.arc_m = arc
	lane.bomb_t = 0.0
	lane.bomb_total = maxf(seconds, 0.001)


## The bomb's own flights after the word: veering aside, dropping on the traveler, splashing.
func _step_bomb(lane: Lane, delta: float) -> void:
	if lane.bomb_mode == "" or lane.bomb_mode == "arc":
		return
	lane.bomb_t += delta
	var u := minf(lane.bomb_t / lane.bomb_total, 1.0)
	if lane.bomb_mode == "splash":
		lane.bomb.scale = Vector3.ONE * lerpf(1.0, float(scene_cfg["bomb"]["splash_scale"]), u)
		if u >= 1.0:
			lane.bomb.visible = false
			lane.bomb_mode = ""
		return
	_bomb_place(lane, u)
	if u < 1.0:
		return
	if lane.bomb_mode == "drop":
		_land_on_traveler(lane)
	else:
		_splash(lane)


func _splash(lane: Lane) -> void:
	lane.bomb_mode = "splash"
	lane.bomb_t = 0.0
	lane.bomb_total = float(scene_cfg["bomb"]["splash_s"])


## The bomb hits: the red flash, the body's flash and the cost of the miss (_apply_miss).
func _land_on_traveler(lane: Lane) -> void:
	lane.bomb.position = _bomb_target(lane)
	_splash(lane)
	lane.flash_left = float(ui["flash_s"])
	lane.flash.color.a = float(ui["flash_alpha"])
	lane.body_view.flash(_color(scene_cfg["traveler"]["hit_tint"]), float(scene_cfg["traveler"]["hit_flash_s"]))
	_apply_miss(lane.word, lane)


## What a miss of `entry` costs `lane`'s traveler. A body-part word: 1 heart, then body_state.hit():
## every piece it took is hidden, a stump caps the part that was hit, with a blood burst and a pool.
## A gamble: its miss_hearts and a blood patch on the body, no piece. Then "-1 ♥" floats up. A fatal
## part makes the traveler dead (its cutscene takes the piece, not the body view here), 0 hearts
## makes it downed (the slump); once nobody is left standing the deer comes (_visual_over). Nothing
## happens once the scene is won or the ending has begun, or to a lane that is already done,
## downed or dead.
func _apply_miss(entry: Dictionary, lane: Lane = null) -> void:
	lane = _l(lane)
	if entry.is_empty() or _phase == "won" or _phase == "deer" or ["cutscene", "slump", "downed", "dead", "done"].has(lane.phase):
		return
	var fx: Dictionary = scene_cfg["body"]["fx"]
	var hearts := 1
	var fatal := false
	if draw.is_gamble(entry):
		hearts = int(entry.get("miss_hearts", 1))
		var patch: MeshInstance3D = lane.body_view.splatter()
		HitFx.blood(self, gore, patch.global_position, float(fx["gamble_blood"]))
	else:
		var result: Dictionary = lane.body.hit(String(entry["part"]))
		lane.hits.append(result)
		fatal = bool(result["dead"])
		var removed: Array = result["removed"]
		if not fatal:
			for r in removed:
				lane.body_view.remove_part(String(r["part"]), String(r["side"]))
			if not removed.is_empty():
				for piece_name in lane.body_view.pieces_for(String(removed[0]["part"]), String(removed[0]["side"])):
					lane.body_view.add_stump(piece_name)
					var at: Vector3 = lane.body_view.joint_world(piece_name)
					HitFx.blood(self, gore, at, float(fx["part_blood"]))
					_add_pool(at, lane)
	var id := lane.id
	GameState.damage_units(id, hearts * GameState.units_per_heart(), String(entry.get("en", "")))
	_say(String(ui["hit_float_text"]), true, lane)
	_stop_repeat(lane)
	if fatal:
		lane.death_cause = String(entry["part"])
		_set_traveler_state(id, DEAD)
		if nobody_standing() or fatal_kills_partner():  # the scene is committed to the ending
			Music.death_fade()
		_begin_cutscene(cutscene_for(String(entry["part"])), lane)
	elif GameState.is_downed(id):
		_set_traveler_state(id, DOWNED)
		if nobody_standing():  # nobody left to revive: the deer is next (a downing with a partner standing is not a death)
			Music.death_fade()
		_begin_slump(lane)
		_start_countdown(lane)


## A small blood pool on the rock under world position `at`.
func _add_pool(at: Vector3, lane: Lane) -> void:
	var pool_cfg: Dictionary = scene_cfg["body"]["pool"]
	var disc := CylinderMesh.new()
	disc.top_radius = float(pool_cfg["radius_m"])
	disc.bottom_radius = float(pool_cfg["radius_m"])
	disc.height = float(pool_cfg["height_m"])
	var pool := Traveler.gray_mesh(disc, _color(pool_cfg["color"]))
	pool.name = "BloodPool"
	add_child(pool)
	pool.global_position = Vector3(at.x, lane.traveler.position.y + float(pool_cfg["lift_m"]), lane.traveler.position.z + float(pool_cfg["z_offset_m"]))
	lane.pools.append(pool)


# ---- Down, dead and the deer (D3b) ----

## The travelers this scene plays (solo: the one the player controls; co-op: both).
func _travelers_in_play() -> Array[String]:
	var ids: Array[String] = []
	for lane in lanes:
		ids.append(lane.id)
	return ids


func traveler_state(id: String) -> String:
	return String(traveler_states.get(id, UP))


func is_traveler_downed(id: String) -> bool:
	return traveler_state(id) == DOWNED


func is_traveler_dead(id: String) -> bool:
	return traveler_state(id) == DEAD


## Only a downed traveler can be revived (the data's revive_allowed, in co-op); a dead one never.
func can_revive(id: String) -> bool:
	return traveler_state(id) == DOWNED and bool(config.get("revive_allowed", true))


## True when no traveler in play is still standing.
func nobody_standing() -> bool:
	for id in _travelers_in_play():
		if traveler_state(id) == UP:
			return false
	return true


func _set_traveler_state(id: String, new_state: String) -> void:
	traveler_states[id] = new_state
	if coop and hearts_hud != null and new_state == DEAD:  # GameState still holds a dead traveler's hearts
		var grey: Dictionary = coop_cfg["hearts_greyed"]
		hearts_hud.set_greyed(id, true, _color(grey["outline_color"]), _color(grey["name_color"]))
	traveler_state_changed.emit(id, new_state)


## The cutscene kind the data names for the fatal word of `part` ("" if it names none).
func cutscene_for(part: String) -> String:
	for w in config["words"]:
		if String(w["part"]) == part:
			return String(w.get("cutscene", ""))
	return ""


## The fatal word's cutscene: input and bombs of this lane are over, the camera pushes in
## (cutscene.gd); in co-op the other lane's bar and bomb wait until it is over.
func _begin_cutscene(kind: String, lane: Lane = null) -> void:
	lane = _l(lane)
	var cutscenes: Dictionary = scene_cfg["cutscenes"]
	if not cutscenes["kinds"].has(kind):
		push_error("fatal word with no cutscene kind '%s': slumping instead" % kind)
		_begin_slump(lane)
		return
	var crater_cfg: Dictionary = scene_cfg["crater"]
	_camera_back = {}
	lane.cutscene = Cutscene.new(kind, cutscenes, {
		"host": self, "view": lane.body_view, "camera": camera, "camera_pos": _camera_home, "camera_look": _camera_look,
		"anchor": lane.traveler.position, "gore": gore, "rng": rng,
		"crater_center": _vec3(crater_cfg["center"]), "crater_radius": float(crater_cfg["radius"]),
	})
	cutscene_kinds.append(kind)
	_leave_intro()
	lane.phase = "cutscene"
	lane.hold_left = float(scene_cfg["ending"]["cutscene_hold_s"])
	_refresh()
	cutscene_started.emit(kind)


## A downed traveler's body slumps, alive.
func _begin_slump(lane: Lane = null) -> void:
	lane = _l(lane)
	lane.body_view.slump()
	_leave_intro()
	lane.phase = "slump"
	lane.hold_left = lane.body_view.slump_seconds() + float(scene_cfg["ending"]["slump_hold_s"])
	_refresh()


## A miss landed before the intro was over (tests): the ending goes on from here, the intro does not.
func _leave_intro() -> void:
	if _phase == "intro":
		_phase = "play"


## The lane's cutscene or slump is over. Nobody left standing (always, in solo): the deer. In
## co-op the partner may still stand: the lane then lies downed (waiting for a revive) or dead, the
## camera eases home and the scene goes on (or is won).
func _visual_over(lane: Lane) -> void:
	if _phase != "play":
		return
	lane.phase = "dead" if traveler_state(lane.id) == DEAD else "downed"
	if nobody_standing():
		_begin_deer(lane)
		return
	var other := other_lane(lane)
	if traveler_state(lane.id) == DEAD and fatal_kills_partner() and other != null and traveler_state(other.id) == UP:
		_begin_partner_ending(lane, other)
		return
	_refresh_lane(lane)
	if lane.cutscene != null:
		_camera_back = {"t": 0.0, "from_pos": camera.position, "from_look": _look_now}
	_check_win()


## Co-op: after a cutscene the camera eases from its close view back home over ending.camera_back_s.
func _step_camera_back(delta: float) -> void:
	if _camera_back.is_empty():
		return
	for lane in lanes:
		if lane.phase == "cutscene":
			_camera_back = {}
			return
	_camera_back["t"] += delta
	var u := smoothstep(0.0, 1.0, float(_camera_back["t"]) / maxf(float(scene_cfg["ending"]["camera_back_s"]), 0.001))
	_look_now = (_camera_back["from_look"] as Vector3).lerp(_camera_look, u)
	camera.look_at_from_position((_camera_back["from_pos"] as Vector3).lerp(_camera_home, u), _look_now)
	if u >= 1.0:
		_camera_back = {}


## The ash thickens and the white deer (foraging.monster, the id in disaster.monster) comes for
## `lane`'s traveler (the last to go down); in co-op it eats the other body too (nobody stands).
func _begin_deer(lane: Lane = null) -> void:
	lane = _l(lane)
	ending_kind = "deer"
	_start_ending(lane, null)


## D4-ii: the deer eats `victim` (downed or dead), then turns on `live` (standing) and tears them
## apart.
func _begin_partner_ending(victim: Lane, live: Lane) -> void:
	ending_kind = "partner"
	partner_victim = victim.id
	partner_live = live.id
	live.phase = "ending"  # no words, no input
	_start_ending(victim, live)
	partner_ending_started.emit(victim.id, live.id)


func _start_ending(lane: Lane, live: Lane) -> void:
	Music.death_fade()  # (a downed countdown that ran out starts here; the other triggers faded earlier)
	var monster: Dictionary = Content.mountain(GameState.game_id)["foraging"]["monster"]
	if String(monster["id"]) != String(config["monster"]):
		push_error("disaster.monster '%s' is not foraging.monster '%s'" % [config["monster"], monster["id"]])
	var ctx := {
		"host": self, "view": lane.body_view, "camera": camera, "anchor": lane.traveler.position, "gore": gore,
		"camera_from_pos": camera.position, "camera_from_look": _look_now,
		"camera_pos": _camera_home, "camera_look": _camera_look,
	}
	if coop:
		ctx["mirror"] = -lane.side  # the deer comes from the outer side of whom it eats
		_silence_lanes()
		if live != null:
			ctx["live"] = {"view": live.body_view, "anchor": live.traveler.position, "pool": _add_pool.bind(live)}
		else:
			var extra: Array = []
			for other in lanes:
				if other != lane and other.body_view.root.visible:
					extra.append({"view": other.body_view, "anchor": other.traveler.position})
			ctx["extra"] = extra
	deer_ending = DeerEnding.new(scene_cfg["ending"], monster, ctx)
	_camera_back = {}
	_phase = "deer"
	_refresh()
	deer_started.emit()


## Co-op ending: bombs, words, countdowns, the revive channel and held directions all stop.
func _silence_lanes() -> void:
	if revive != null:
		revive.cancel()
	for lane in lanes:
		_stop_repeat(lane)
		_clear_countdown(lane)
		lane.bomb.visible = false
		lane.bomb_mode = ""


func fatal_kills_partner() -> bool:
	return bool(config.get("fatal_kills_partner", true))


## K0a: true = a downed countdown that runs out sends the deer for the downed traveler and then the
## partner (D4-ii); false = the traveler bleeds out and the partner plays on.
func countdown_kills_partner() -> bool:
	return bool(config.get("countdown_kills_partner", true))


## Why `id`'s traveler is dead: the fatal word's part key or "bleed_out"; "" while alive.
func death_cause(id: String) -> String:
	var lane := lane_of(id)
	return lane.death_cause if lane != null else ""


## True from the fatal landing on in solo (a cutscene, a slump or the deer: no pause, no input). In
## co-op only the deer: the other traveler plays on, and the pause is shared.
func is_ending() -> bool:
	return state == "cutscene" or state == "slump" or state == "deer"


## True while a lane's bomb is on screen (the first lane's, or `lane`'s).
func bomb_flying(lane: Lane = null) -> bool:
	return _l(lane).bomb.visible


func _say(text: String, is_hit: bool, lane: Lane = null) -> void:
	lane = _l(lane)
	lane.last_float = text
	var cfg: Dictionary = scene_cfg["float"].duplicate()
	if is_hit:
		cfg["color"] = cfg["hit_color"]
	FloatLabel.make(self, text, lane.traveler.position + Vector3.UP * float(cfg["height_m"]), cfg)


## The camera shakes by the strength of the eruption phase now (shake_m of the look; 0 = still).
func _shake() -> void:
	var amp := float(eruption.look["shake_m"])
	var hz := float(scene_cfg["shake_hz"])
	camera.position = _camera_home + Vector3(sin(_elapsed * hz * TAU), cos(_elapsed * hz * 1.3 * TAU), 0.0) * amp


## The camera is at home and free to shake: not in a cutscene, not easing home from one, not
## under the deer.
func _shake_allowed() -> bool:
	return (_phase == "intro" or _phase == "play" or _phase == "won") and _camera_back.is_empty() and not _cutscene_playing()


# ---- The eruption's look (D5) ----

## The share of words done, 0..1: solo the traveler's count over words_to_win; co-op the average of
## that over the travelers who are not dead. If nobody is left alive, the last value.
func eruption_progress() -> float:
	var total := 0.0
	var alive := 0
	var needed := float(words_to_win())
	for lane in lanes:
		if traveler_state(lane.id) == DEAD:
			continue
		total += clampf(float(lane.count) / needed, 0.0, 1.0)
		alive += 1
	if alive > 0:
		_last_progress = total / float(alive)
	return _last_progress


## Puts the eruption's look on the sky, the ash, the crater and its light.
func _apply_look() -> void:
	var look: Dictionary = eruption.look
	sky_environment.background_color = look["sky"]
	_ash_material.albedo_color = look["ash"]
	var density := clampf(float(look["ash_density"]), 0.0, 1.0)
	ash.amount_ratio = density
	if ash.emitting != (density > 0.0):
		ash.emitting = density > 0.0
	var glow := float(look["glow"])
	_crater_material.emission_energy_multiplier = _crater_energy * glow
	_glow_light.light_energy = _crater_light_energy * glow


## The falling ash: a box of flecks over the scene (scene.ash), shown by the look's ash_density.
func _build_ash() -> void:
	var cfg: Dictionary = scene_cfg["ash"]
	_ash_material = StandardMaterial3D.new()
	_ash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ash_material.albedo_color = eruption.look["ash"]
	var fleck := SphereMesh.new()
	fleck.radius = float(cfg["fleck_m"]) / 2.0
	fleck.height = float(cfg["fleck_m"])
	fleck.radial_segments = 6
	fleck.rings = 3
	fleck.material = _ash_material
	var process := ParticleProcessMaterial.new()
	var size := _vec3(cfg["size"])
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = size / 2.0
	process.direction = Vector3.DOWN
	process.spread = 25.0
	process.initial_velocity_min = float(cfg["fall_mps"]) * 0.7
	process.initial_velocity_max = float(cfg["fall_mps"]) * 1.3
	process.gravity = Vector3(float(cfg["drift_mps"]), 0.0, 0.0)
	ash = GPUParticles3D.new()
	ash.name = "Ash"
	ash.amount = int(cfg["amount"])
	ash.lifetime = float(cfg["lifetime_s"])
	ash.preprocess = float(cfg["lifetime_s"])
	ash.process_material = process
	ash.draw_pass_1 = fleck
	ash.visibility_aabb = AABB(-size / 2.0 - Vector3.ONE, size + Vector3.ONE * 2.0)
	ash.emitting = false
	add_child(ash)
	ash.position = _vec3(cfg["center"])


# ---- The win (D5) ----

## The scene is won: no more bombs, the look settles, and the sequence (win_sequence.gd) begins.
func _set_won() -> void:
	if _phase == "won":
		return
	_phase = "won"
	Music.fade_out(float(Content.mountain(GameState.game_id).get("music", {}).get("change_fade_s", 2.0)))  # the settle begins: the hold before the next scene is silent
	win = WinSequence.new(win_cfg)
	win_state = win.phase
	eruption.settle_to(Eruption.look_from(win_cfg["settle"]), win.settle_seconds())
	for lane in lanes:
		_stop_repeat(lane)
		if lane.bomb_mode == "arc":  # one still on its way to a traveler: gone (a veer or a splash plays out)
			lane.bomb.visible = false
			lane.bomb_mode = ""


func _step_win(delta: float) -> void:
	eruption.advance(delta)
	if key_node != null:
		key_node.advance(delta)
	for event in win.tick(delta):
		match event:
			"key_shown":
				_show_key()
			"key_taken":
				_take_key()
			"fade_started":
				GameState.store_pending_bank(String(config["next_id"]), win.carried_state(lanes))
				win_fade_started.emit()
			"faded":
				_win_faded()
	if win.phase != WinSequence.BLACK:
		win_state = win.phase
	if win.phase == WinSequence.FADE or win.phase == WinSequence.BLACK:
		ending_hud.set_alpha(win.fade_alpha())


## The key lies on the rock at the rim's edge, glinting.
func _show_key() -> void:
	var cfg: Dictionary = win_cfg["key"]
	key_node = KeyProp.new()
	key_node.setup(cfg)
	add_child(key_node)
	key_node.position = _vec3(cfg["at"])
	key_shown.emit()


## The glint is over: the key goes into the backpack by itself ("+1 열쇠" floats up). Never twice.
func _take_key() -> void:
	var cfg: Dictionary = win_cfg["key"]
	var at := _vec3(cfg["at"])
	if key_node != null:
		at = key_node.position
		remove_child(key_node)
		key_node.queue_free()
		key_node = null
	var item := String(cfg["item"])
	if GameState.inventory.count(item) < 1 and GameState.inventory.add(item):
		key_given += 1
		var float_cfg: Dictionary = scene_cfg["float"]
		FloatLabel.make(self, String(cfg["pickup_text"]), at + Vector3.UP * float(cfg["float_lift_m"]), float_cfg)
	key_taken.emit()


## The screen is black: the next scene, or the hold line if none is built.
func _win_faded() -> void:
	ending_hud.set_alpha(1.0)
	var target := String(config["next_id"])
	var path: String = win.scene_path(target)
	if path == "" or debug_carry:  # K2a: --debug-carry keeps the black hold screen even where a scene is built
		win_state = "hold"
		ending_hud.show_line(win.hold_text(target))
		if debug_carry:
			ending_hud.show_carry(carry_report(GameState.pending_bank))
		return
	win_state = "handed_off"
	win_handoff.emit(target, path)
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(path)


## --debug-carry: one line per traveler of the pending bank: name, hearts, lost parts with their
## sides, death_cause.
func carry_report(bank: Dictionary) -> String:
	var rows: Array[String] = []
	for t in GameState.TRAVELERS:
		var state: Dictionary = bank.get("carried", {}).get(t, {})
		var lost: Dictionary = state.get("lost", {})
		var parts: Array[String] = []
		for part in lost:
			var sides: Array = (lost[part] as Array).filter(func(s) -> bool: return String(s) != "")
			parts.append(String(part) if sides.is_empty() else "%s (%s)" % [part, "+".join(PackedStringArray(sides))])
		var hearts := float(bank.get("units", {}).get(t, 0)) / float(GameState.units_per_heart())
		rows.append("%s: hearts %s | lost: %s | death_cause: %s" % [t, str(hearts), ", ".join(PackedStringArray(parts)) if not parts.is_empty() else "none", String(state.get("death_cause", "")) if String(state.get("death_cause", "")) != "" else "none"])
	return "\n".join(PackedStringArray(rows))


# ---- Reviving (co-op) ----

## Where each traveler stands over (x, z), for the revive's reach.
func _positions() -> Dictionary:
	var positions := {}
	for lane in lanes:
		positions[lane.id] = Vector2(lane.traveler.position.x, lane.traveler.position.z)
	return positions


## Whether `lane`'s traveler can give now: standing, and not in the middle of going down or dying.
func can_give(lane: Lane) -> bool:
	return coop and _phase == "play" and traveler_state(lane.id) == UP and ["word", "gap", "done"].has(lane.phase)


## The give action of `lane`'s player: starts the revive channel on the downed partner with a
## 쌍화탕 or 공진단 from the backpack (Revive.press), or shows the "No 쌍화탕 or 공진단 to revive."
## note on their half. Returns what Revive.press returns: "started", "busy", "no_item" or "none"
## (nobody downed to give to, or revive_allowed is off).
func press_give(lane: Lane = null) -> String:
	lane = _l(lane)
	var other := other_lane(lane)
	if not can_give(lane) or other == null or not can_revive(other.id):
		return "none"
	var result: String = revive.press(lane.id, _positions())
	if result == "no_item":
		revive_lane = lane
	elif result == "started":
		revive_lane = lane
		_stop_repeat(lane)
	return result


## The channel's countdown and its outcome (Revive.tick). Waits while a cutscene plays.
func _step_revive(delta: float) -> void:
	if revive == null:
		return
	var rescuer: String = revive.rescuer if revive.is_channeling() else ""
	for event in revive.tick(0.0 if _cutscene_playing() else delta, rescuer, _positions()):
		match String(event["event"]):
			"revived":
				_on_revived(lane_of(String(event["id"])))
			"cancelled":
				if String(event["why"]) != "gone":
					revive.note = String(coop_cfg["texts"]["interrupted"])
					revive.note_left = revive.note_s


## A downed traveler stands up again (hearts and the elixir were taken in Revive.tick): the body
## rises, their own count goes on with a new word after the gap.
func _on_revived(lane: Lane) -> void:
	if lane == null:
		return
	traveler_states[lane.id] = UP
	_clear_countdown(lane)
	lane.body_view.unslump()
	lane.phase = "gap"
	lane.hold_left = float(scene_cfg["gap_s"])
	_refresh()
	traveler_state_changed.emit(lane.id, UP)


# ---- The downed countdown (co-op, D4-ii) ----

## A traveler is downed: downed_countdown_s starts (0 or less = off) with its big number over the body.
func _start_countdown(lane: Lane) -> void:
	var seconds := float(config.get("downed_countdown_s", 0.0))
	if not coop or seconds <= 0.0:
		return
	lane.downed_left = seconds
	if lane.countdown_label == null:
		var look: Dictionary = coop_cfg["countdown"]
		var label := Label3D.new()
		label.name = "DownedCountdown"
		label.font = FONT
		label.font_size = int(look["font_size"])
		label.pixel_size = float(look["pixel_size"])
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.shaded = false
		label.no_depth_test = true
		label.render_priority = int(look["render_priority"])
		label.outline_render_priority = int(look["render_priority"]) - 1
		label.outline_size = 24
		label.outline_modulate = Color(0.08, 0.06, 0.1)
		label.modulate = _color(look["color"])
		add_child(label)
		label.global_position = lane.traveler.position + Vector3.UP * float(look["height_m"])
		lane.countdown_label = label
	lane.countdown_label.visible = true
	_show_countdown(lane)


func _clear_countdown(lane: Lane) -> void:
	lane.downed_left = -1.0
	if lane.countdown_label != null:
		lane.countdown_label.visible = false


func _show_countdown(lane: Lane) -> void:
	lane.countdown_label.text = String(coop_cfg["texts"]["countdown"]) % maxi(ceili(lane.downed_left), 0)


## The seconds left of `lane`'s downed countdown (-1: none running).
func countdown_left(lane: Lane = null) -> float:
	return _l(lane).downed_left


## Counts down every downed lane (not while a cutscene plays); at 0, with countdown_kills_partner
## on, the ending begins: the partner ending if the other traveler still stands, else the deer for
## the bodies. With it off the traveler bleeds out (_bleed_out).
func _step_countdowns(delta: float) -> void:
	if _cutscene_playing():
		return
	for lane in lanes:
		if lane.downed_left < 0.0 or traveler_state(lane.id) != DOWNED:
			continue
		lane.downed_left = maxf(lane.downed_left - delta, 0.0)
		_show_countdown(lane)
		if lane.downed_left > 0.0:
			continue
		var other := other_lane(lane)
		if not countdown_kills_partner():
			_bleed_out(lane)
		elif other != null and traveler_state(other.id) == UP:
			_begin_partner_ending(lane, other)
		else:
			_begin_deer(lane)
		return


## K0a: a downed traveler's countdown ran out: dead for good, the slumped body stays. A revive
## channel on them is cancelled (nothing was spent: the elixir goes at the end of a channel). If
## nobody is left standing the deer comes at once; else the partner plays on, or wins.
func _bleed_out(lane: Lane) -> void:
	_clear_countdown(lane)
	if revive != null and revive.is_channeling() and revive.target == lane.id:
		revive.cancel()
	lane.death_cause = BLEED_OUT
	lane.phase = "dead"
	_set_traveler_state(lane.id, DEAD)
	_refresh_lane(lane)
	if nobody_standing():
		_begin_deer(lane)
	else:
		_check_win()


func _cutscene_playing() -> bool:
	for lane in lanes:
		if lane.phase == "cutscene":
			return true
	return false


## The revive bar and the note on a lane's half.
func _update_extras(lane: Lane) -> void:
	if lane.revive_bar == null:
		return
	var channeling := is_reviving(lane)
	lane.revive_bar.visible = channeling
	if channeling:
		lane.revive_fill.size.x = lane.revive_bar.custom_minimum_size.x * revive.progress()
	var text := ""
	if channeling:
		text = String(coop_cfg["texts"]["reviving"])
	elif revive != null and revive_lane == lane and revive.note != "":
		text = revive.note
	lane.note_label.text = text
	lane.note_label.visible = text != ""


# ---- The HUD ----

func _build_word_ui(lane: Lane) -> void:
	var u := _lane_ui
	for child in lane.slots_row.get_children() + lane.tray_row.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	lane.blocks.clear()
	lane.slot_buttons.clear()
	lane.tile_buttons.clear()
	var slot := 0
	for size in syllable_sizes(String(lane.word.get("ko", ""))):
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lane.slots_row.add_child(column)
		var block := _label(int(u["block_font_size"]), _color(u["text_color"]))
		block.custom_minimum_size = _vec2(u["block_size"])
		block.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		column.add_child(block)
		lane.blocks.append(block)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(row)
		for k in size:
			var button := _button(int(u["slot_font_size"]), _vec2(u["slot_size"]))
			button.pressed.connect(click_slot.bind(slot, lane))
			row.add_child(button)
			lane.slot_buttons.append(button)
			slot += 1
	for i in lane.tiles.size():
		var tile := _button(int(u["tile_font_size"]), _vec2(u["tile_size"]))
		tile.text = lane.tiles[i]
		tile.pressed.connect(click_tile.bind(i, lane))
		lane.tray_row.add_child(tile)
		lane.tile_buttons.append(tile)


## The Korean of the word up now (the first lane's, or `lane`'s).
func letters_word(lane: Lane = null) -> String:
	return String(_l(lane).word.get("ko", ""))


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
func block_texts(lane: Lane = null) -> Array[String]:
	var texts: Array[String] = []
	for block in _l(lane).blocks:
		texts.append(block.text)
	return texts


func tile_buttons(lane: Lane = null) -> Array[Button]:
	return _l(lane).tile_buttons


func slot_buttons(lane: Lane = null) -> Array[Button]:
	return _l(lane).slot_buttons


## True from the win on (D5: there is no win text any more; the sequence is the win).
func win_shown() -> bool:
	return _phase == "won"


## What a lane's half says when it has no word: SAFE, DOWN or DEAD (co-op only).
func status_text(lane: Lane) -> String:
	if not coop or _phase != "play":
		return ""
	var texts: Dictionary = coop_cfg["texts"]
	match lane.phase:
		"done":
			return String(texts["safe"])
		"downed":
			return String(texts["down"])
		"dead":
			return String(texts["dead"])
	return ""


func _refresh() -> void:
	for lane in lanes:
		_refresh_lane(lane)


func _refresh_lane(lane: Lane) -> void:
	var playing := _phase == "play" and (lane.phase == "word" or lane.phase == "gap")
	var status := status_text(lane)
	lane.prompt.text = String(lane.word.get("en", "")) if playing else status
	lane.prompt.visible = playing or status != ""
	lane.bar.visible = playing
	lane.slots_row.visible = playing
	lane.tray_row.visible = playing
	lane.count_label.text = String(ui["count_text"]) % [lane.count, words_to_win()]
	var slot := 0
	var sizes := syllable_sizes(String(lane.word.get("ko", "")))
	for b in sizes.size():
		var parts: Array[String] = []
		for k in sizes[b]:
			if slot + k < lane.placed.size():
				parts.append(lane.tiles[lane.placed[slot + k]])
		lane.blocks[b].text = block_text(parts)
		slot += sizes[b]
	for k in lane.slot_buttons.size():
		lane.slot_buttons[k].text = lane.tiles[lane.placed[k]] if k < lane.placed.size() else ""
		_set_style(lane.slot_buttons[k], _style["slot"])
	for i in lane.tile_buttons.size():
		var on_cursor := i == lane.cursor and lane.phase == "word"
		var key := ("used_cursor" if on_cursor else "used") if lane.used[i] else ("cursor" if on_cursor else "tile")
		_set_style(lane.tile_buttons[i], _style[key])
		lane.tile_buttons[i].add_theme_color_override("font_color", _color(ui["used_text_color"] if lane.used[i] else ui["text_color"]))
	_update_bar(lane)


func _update_bar(lane: Lane) -> void:
	lane.bar_ratio = clampf(lane.time_left / lane.word_seconds, 0.0, 1.0) if lane.word_seconds > 0.0 else 1.0
	lane.bar_fill.size.x = lane.bar.custom_minimum_size.x * lane.bar_ratio


# ---- The pause menu ----

## Esc / Options: opens the pause menu and pauses the tree (every bar, bomb and the intro stop).
func open_pause_menu() -> bool:
	if restarting or is_ending() or _phase == "deer" or not pause_menu.open(true):
		return false
	for lane in lanes:
		_stop_repeat(lane)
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
	for lane in lanes:
		lane.death_cause = ""
	GameState.discard_pending_bank()  # a restart from the hold (or the fade) throws away what the win stored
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
