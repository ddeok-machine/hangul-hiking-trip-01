extends Node3D
## Gray-box foraging map. Stage size and start positions come from
## data/mountains/<game>.json ("foraging"). Coordinates: x = along the stage
## (0..width), z = depth (-depth/2 far .. +depth/2 near the camera), 1 unit = 1 m.

const Traveler := preload("res://scenes/foraging/traveler.gd")
const Terrain := preload("res://scenes/foraging/terrain.gd")
const Plant := preload("res://scenes/foraging/plant.gd")
const Prop := preload("res://scenes/foraging/prop.gd")
const Discovery := preload("res://scenes/foraging/discovery.gd")
const DiscoveryHud := preload("res://scenes/foraging/discovery_hud.gd")
const Picking := preload("res://scenes/foraging/picking.gd")
const BasketHud := preload("res://scenes/foraging/basket_hud.gd")
const Spelling := preload("res://scenes/foraging/spelling.gd")
const SpellingHud := preload("res://scenes/foraging/spelling_hud.gd")
const SteamSound := preload("res://scenes/foraging/steam_sound.gd")
const Damage := preload("res://scenes/foraging/damage.gd")
const Spares := preload("res://scenes/foraging/spares.gd")
const HeartsHud := preload("res://scenes/foraging/hearts_hud.gd")
const Stuck := preload("res://scenes/foraging/stuck.gd")
const Countdown := preload("res://scenes/foraging/countdown.gd")
const KillTimeline := preload("res://scenes/foraging/kill_timeline.gd")
const StuckHud := preload("res://scenes/foraging/stuck_hud.gd")
const CountdownMusic := preload("res://scenes/foraging/countdown_music.gd")
const DownedCountdown := preload("res://scenes/foraging/downed_countdown.gd")
const Deer := preload("res://scenes/foraging/deer.gd")
const PauseMenu := preload("res://scenes/foraging/pause_menu.gd")
const PauseMenuHud := preload("res://scenes/foraging/pause_menu_hud.gd")
const Backpack := preload("res://scenes/foraging/backpack.gd")
const BackpackHud := preload("res://scenes/foraging/backpack_hud.gd")
const NotebookLogic := preload("res://scenes/foraging/notebook.gd")
const RewardTable := preload("res://scripts/reward_table.gd")
const DecoyPlacement := preload("res://scenes/foraging/decoy_placement.gd")
const ChaosPiles := preload("res://scenes/foraging/chaos_piles.gd")
const Pile := preload("res://scenes/foraging/pile.gd")
const DecoyGore := preload("res://scenes/foraging/decoy_gore.gd")
const DecoyGoreFx := preload("res://scenes/foraging/decoy_gore_fx.gd")
const HitFx := preload("res://scenes/foraging/hit_fx.gd")
const ReachRing := preload("res://scenes/foraging/reach_ring.gd")
const FloatLabel := preload("res://scenes/foraging/float_label.gd")
const GroundItems := preload("res://scenes/foraging/ground_items.gd")
const Ending := preload("res://scenes/foraging/ending.gd")
const ExitNote := preload("res://scenes/foraging/exit_note.gd")
const DeadTree := preload("res://scenes/foraging/dead_tree.gd")
const EndingHud := preload("res://scenes/foraging/ending_hud.gd")
const Revive := preload("res://scenes/foraging/revive.gd")
const ReviveView := preload("res://scenes/foraging/revive_view.gd")
const PLANT_FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

const CAMERA_PITCH_DEG := 28.0  # angled down, like a 90s beat-em-up
const CAMERA_DISTANCE := 30.0   # orthographic: only needs to clear the stage
const CAMERA_FOLLOW_RATE := 6.0
const CAMERA_LEAD := 4.0        # aims this far ahead (into the scene) of the player
const PARTNER_STOP_DISTANCE := 1.6
const TRAVELER_MARGIN := 0.4    # keeps a traveler's body inside the stage
const FADE_REACH := 14.0        # how far toward the camera a prop can still cover a traveler
const FADE_CELL := 4.0          # props are bucketed by x so only those near a traveler are checked
const FADE_SAMPLE_HEIGHTS := [0.3, 0.85, 1.5]  # feet, waist and head of a traveler

const NEAR_SAMPLES := 8        # heights sampled across the view when finding how far the near edge must pull back
const GROUND_STEP := 1.0       # metres between ground mesh vertices along x
const KEEP_OUT := 1.8           # props are pushed this far from plants, trees and starts
const SLOT_KEEP_OUT := 2.6      # ...and this far from every spot a decoy or a chaos pile can be rolled to
const NUDGE_PASSES := 12         # a pushed prop can land near another point, so repeat
const TOOLTIP_OFFSET := Vector2(16.0, 18.0)
const WALK_UP_TIP_LIFT := 1.2   # metres above a plant where its walk-up name is anchored
const GROW_MIN_SCALE := 0.001   # a spare starts here, not at 0, which a transform cannot hold

const NESTOR_COLOR := Color(0.36, 0.45, 0.65)    # slate blue
const FERNANDA_COLOR := Color(0.95, 0.55, 0.70)  # pink

## Set by tests (and nothing else) before a map is built. `seed_override` >= 0 fixes
## the placement seed (a --placement-seed=N user argument does the same when this is
## -1); `legacy_layout` puts the decoys back at the fixed positions of
## foraging.plants.placed and rolls no chaos piles, for tests written for that layout.
## It is false in the game and set by nothing but the tests. `LEGACY_OUTCOMES` are the
## fixed harm/reward roles those older tests expect of each decoy kind, used only then.
static var seed_override := -1
static var legacy_layout := false
## Set by tests: acts as the --debug-notes user argument (every note of data/notes goes
## into the backpack at scene start, as if gained in the scene).
static var debug_notes_override := false
const LEGACY_OUTCOMES := {"keuncheonnamseong": "harm", "butsunnamu": "harm", "norugui": "reward", "deulchuknamu": "reward"}

var stage_width: float = 0.0
var stage_depth: float = 0.0
## Everything drawn as ground (walkable stage + apron), and the ridge footprint
## behind it, as Rect2s over (x, z).
var ground_rect := Rect2()
var backdrop_rect := Rect2()
var near_margin := 0.3    # feet stop this far (m, along z) above the bottom of the screen (data: walk_limit)
## Every backdrop piece as {"data", "base", "top", "aabb"}: base and top are
## world heights, aabb is the piece's world-space box.
var backdrop_pieces: Array[Dictionary] = []
## Height of the ground as a function of x, and the zones along it.
var terrain: Terrain
var zones: Array = []
## Every plant on the map, and the keep-out points (plants, scenery, starts)
## as Vector2s over (x, z).
var plants: Array[Node3D] = []
var keep_out: Array[Vector2] = []
var slot_keep_out: Array[Vector2] = []
## Which target kinds the travelers have walked up to, and the HUD that lists them.
var discovery
var discovery_hud: CanvasLayer
## Which letters are still on their plants and what is in the basket, and the basket's HUD.
var picking
var basket_hud: CanvasLayer
## What has been spelled, and the spelling view. Opening the view pauses the
## tree; the HUDs run while paused (process mode ALWAYS), the map does not.
var spelling
var spelling_hud: CanvasLayer
## What a failed syllable costs, applied when the spelling view has closed.
var damage
var hearts_hud: CanvasLayer
## Spare plants: which words earned one, and the spares themselves (they are in
## `plants` too, after the placed ones).
var spares
var spare_plants: Array[Node3D] = []
## The scene's ending (data: foraging.ending): its rules, the 고사목 and the black. The
## sixth finished word opens the exit (`exit_open`): the 고사목 opens a gap, the exit note
## flies in (`note_node`, its phase is `ending_logic.phase`) and the human traveler may
## walk out. `exit_state` is "" while the scene plays, "fading" while the screen goes
## black (input is blocked), "hold" once it is black and the next scene is not built (a
## debug line shows), "handed_off" once the next scene has been asked for.
var ending: Dictionary = {}
var ending_logic
var ending_hud: CanvasLayer
var ending_rng := RandomNumberGenerator.new()
var dead_tree
var note_node: Node3D
var exit_open := false
var exit_state := ""
var note_spot_source := ""   # how the latest landing spot was found ("random", "scan", "none valid")
## Set from the moment both travelers die (begin_death_beat), or from the last
## second of the stuck countdown (_tick_stuck), until the scene is restarted:
## picks, walks, hover names and opening the spelling view are ignored.
var restarting := false
## The pause menu (the `pause` action: Esc, Options): its rules and its HUD. While it is open the tree is paused
## and `picks_allowed()` is false, but `restarting` is not set (that would block
## Resume). `music_silenced` is true while it holds the countdown music still.
var pause_menu
var pause_hud: CanvasLayer
var music_silenced: bool:
	get: return _music.silenced if _music != null else false
## The decoys (how many, which kind, where, harm or reward, which letter) and where the
## chaos DDEOK piles lie (data: foraging.decoy_placement, foraging.chaos_piles). Both are
## rolled once, in _ready, from `placement_seed`: the decoys with `placement_rng`, the
## piles with `pile_rng` (seeded from the same seed). Nothing rolls again until the scene
## is built anew (first load, death restart, Restart scene). `layout` is {"decoys",
## "source", "attempts"}; `piles` are the pile nodes in picking order (null once picked).
## `harm_units` is what one harm outcome costs the picker, in half-units.
var placement_seed := 0
var placement_rng := RandomNumberGenerator.new()
var pile_rng := RandomNumberGenerator.new()
var decoy_placement
var layout: Dictionary = {}
var chaos_piles
var pile_roll: Array[Dictionary] = []
var piles: Array[Node3D] = []
var placement_rolls := 0
var harm_units := 1
## Fernanda's backpack (Tab, right Shift or right Ctrl): its rules and its HUD. It
## pauses the map exactly as the pause menu does and is never open together with
## it or with the spelling view. `restarting` is not set while it is open.
var backpack
var backpack_hud: CanvasLayer
## The items dropped on the ground; they last as long as the scene does.
var ground_items
## What a finished word gives (data: foraging.word_rewards): `word_reward_count` of the
## plant item `word_items[word id]`, floated up from the traveler who spelled it.
var word_rewards: Dictionary = {}
## What reward decoys give (data: foraging.decoy_rewards): the weighted table, the
## random source it is rolled with (randomized once per scene start; tests may
## replace it with anything that has randi_range) and the rise of the floating label.
var reward_table
var reward_rng = RandomNumberGenerator.new()
var reward_label_config: Dictionary = {}
## The gore beat after a harm decoy (data: foraging.decoy_gore): its table, the
## node-free state, and the picker's shape-drawing node while it plays. While a
## beat runs (or the death after a lethal one is due on the next tick) picks, the
## spelling view, both menus and walking are refused and the stuck countdown and
## its music stand still. `restarting` is not used for this.
var gore_table: Dictionary = {}
var decoy_gore
var _gore_fx: Node3D
var _gore_lethal := false     # the pick that started the beat killed the picker (and so both)
var _death_pending := false   # the beat is over; begin_death_beat() runs on the next tick_gore()
## Data: foraging.stuck_music.
var music_config: Dictionary = {}
## The stuck countdown (see Stuck, Countdown), its HUD and the verdict of the
## latest evaluation: {"stuck", "reason", "plan"}. `stuck_log` keeps every
## evaluation: {"event", "stuck", "reason"}.
var countdown
## Prompt 9c-ii. The downed countdown (a DownedCountdown, whose `clock` is a Countdown like the
## stuck one): shares the HUD (it shows the clock with less time left) and the music.
var downed_countdown
var stuck_hud: CanvasLayer
var stuck_verdict: Dictionary = {"stuck": false, "reason": "not evaluated", "plan": []}
var stuck_log: Array[Dictionary] = []
## The monster (data: foraging.monster): its kill timeline once the countdown ran
## out, the deer node, and the travelers in the order it hits them.
var monster: Dictionary = {}
var kill
var deer: Node3D
var _monster_spare := ""  # the downed traveler the deer leaves alone (the downed countdown's monster)
var kill_order: Array[String] = []
## The placeholder countdown music: whether it is meant to be playing, how many
## times it started and stopped, and how many calls reached the audio player
## (always 0 headless, where nothing is played).
## (The player itself is the shared CountdownMusic node; these read through to it.)
var music_playing: bool:
	get: return _music.playing if _music != null else false
var music_starts: int:
	get: return _music.starts if _music != null else 0
var music_stops: int:
	get: return _music.stops if _music != null else 0
var audio_calls: int:
	get: return _music.audio_calls if _music != null else 0
## Placeholder gore and the death beat (data: foraging.gore_placeholder).
var gore: Dictionary = {}
var travelers: Dictionary = {}
var player: CharacterBody3D
var partner: CharacterBody3D
## Prompt 9b-iv. Downed travelers and reviving them (shared with the animal scene): the logic,
## how it is drawn, and rules.json `revive`.
var revive
var revive_view: Node3D
var revive_config: Dictionary = {}

var fade_opacity := 1.0   # opacity of a prop covering a traveler (data: prop_fade)
var fade_time := 0.2      # seconds to fade in or out (data: prop_fade)
var tooltip_steady_time := 0.5   # seconds the hover name stays solid (data: tooltip)
var tooltip_flicker_time := 0.4  # seconds it then flickers before it is gone (data: tooltip)
var tooltip_flicker_rate := 10.0  # visible/hidden changes per second while flickering (data: tooltip)

## Both travelers have died: the death beat starts (the screen dims) and the
## scene restarts when it ends.
signal death_beat_started
signal restarted
## The sixth word is done: the gap is open and the exit note is on its way.
signal exit_opened
signal note_landed
signal note_picked
## The human traveler entered the exit and the screen starts to go black / the next
## scene (target id and scene path) has been asked for.
signal exit_started
signal exit_handoff(target_id: String, path: String)

var _aim_height := 0.0
var _beat_left := -1.0  # seconds of death beat left; -1 when none is playing
var _dim: ColorRect
var _steam_stream: AudioStreamWAV
var _music: Node  # CountdownMusic
var _music_stream: AudioStreamWAV:
	get: return _music.stream
var _music_player: AudioStreamPlayer:
	get: return _music.player
	set(value): _music.player = value
var _music_tween: Tween:
	get: return _music.tween
	set(value): _music.tween = value
var _deer_start := Vector3.ZERO  # just off the left edge of the screen, where the deer leaps from
var _tooltip: PanelContainer
var _tooltip_label: Label
var _hover_plant: Node3D   # the plant under the mouse
var _tip_plant: Node3D     # the plant whose name is up (hover or walk-up; the latest wins)
var _tip_by_mouse := false
var _hover_time := 0.0
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _ring_time := 0.0
var _ring_plant: Node3D
var _props_by_cell: Dictionary = {}  # int cell of x -> Array of Prop
var _fading: Dictionary = {}         # Prop -> true, while its opacity is not 1.0
var _kinds: Dictionary = {}          # plant kind id -> its data
var _growing: Array[Dictionary] = [] # spares growing in: {"plant", "index", "left"}

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	var config: Dictionary = Content.mountain(GameState.game_id).get("foraging", {})
	if config.is_empty():
		push_error("No foraging data for %s" % GameState.game_id)
		return
	Music.play_playlist("foraging")  # a restart finds it playing and changes nothing
	stage_width = float(config["stage"]["width"])
	stage_depth = float(config["stage"]["depth"])
	var apron: Dictionary = config["apron"]
	var side := float(apron["sides"])
	var far := float(apron["far"])
	ground_rect = Rect2(
		Vector2(-side, -stage_depth / 2.0 - far),
		Vector2(stage_width + 2.0 * side, stage_depth + far + side))
	near_margin = float(config["walk_limit"]["near_margin"])
	var backdrop_depth := float(config["backdrop"]["depth"])
	backdrop_rect = Rect2(
		Vector2(ground_rect.position.x, ground_rect.position.y - backdrop_depth),
		Vector2(ground_rect.size.x, backdrop_depth))
	fade_opacity = float(config["prop_fade"]["opacity"])
	fade_time = float(config["prop_fade"]["time"])
	tooltip_steady_time = float(config["tooltip"]["steady_time"])
	tooltip_flicker_time = float(config["tooltip"]["flicker_time"])
	tooltip_flicker_rate = float(config["tooltip"]["flicker_rate"])
	terrain = Terrain.new(config["terrain"]["points"])
	zones = config["zones"]
	for id in GameState.TRAVELERS:
		keep_out.append(Vector2(float(config["start"][id][0]), float(config["start"][id][1])))
	var plants_cfg: Dictionary = _roll_decoys(config)
	_build_plants(plants_cfg, config["plants"])
	_build_scenery(config["scenery"])
	_build_ending(config["ending"])
	_build_ground()
	_build_backdrop(config["backdrop"]["pieces"])
	_build_props(config["props"])
	_build_tooltip()
	discovery = Discovery.new(config["discovery"], plants_cfg)
	discovery_hud = DiscoveryHud.new()
	add_child(discovery_hud)
	picking = Picking.new(config["picking"], plants_cfg, config["reach_ring"])
	spelling = Spelling.new(config["spelling_view"], plants_cfg, picking.basket)
	discovery_hud.setup(discovery, spelling)
	discovery_hud.entry_pressed.connect(open_spelling)
	discovery_hud.open_gate = _word_select_allowed
	_build_ring()
	_build_piles(config, plants_cfg)
	basket_hud = BasketHud.new()
	add_child(basket_hud)
	basket_hud.setup(picking, config["basket_hud"])
	spelling_hud = SpellingHud.new()
	add_child(spelling_hud)
	spelling_hud.setup(spelling, basket_hud, config["keyboard_select"])
	spelling_hud.changed.connect(_on_spelling_changed)
	spelling_hud.closed.connect(_on_spelling_closed)
	damage = Damage.new(config["damage"])
	gore = config["gore_placeholder"]
	spelling.syllable_failed.connect(_on_syllable_failed)
	spares = Spares.new(config["spares"], plants_cfg)
	spelling.word_completed.connect(spares.queue)
	word_rewards = config["word_rewards"]
	spelling.word_completed.connect(_on_word_completed)
	hearts_hud = HeartsHud.new()
	add_child(hearts_hud)
	hearts_hud.setup(config["hearts_hud"])
	countdown = Countdown.new(config["stuck"])
	stuck_hud = StuckHud.new()
	add_child(stuck_hud)
	stuck_hud.setup(config["stuck"])
	monster = config["monster"]
	music_config = config["stuck_music"]
	_music = CountdownMusic.new()
	add_child(_music)
	_music.setup(music_config)
	downed_countdown = DownedCountdown.new(Content.rules["revive"], config["stuck"])
	pause_menu = PauseMenu.new()
	pause_hud = PauseMenuHud.new()
	add_child(pause_hud)
	pause_hud.setup(pause_menu, config["pause_menu"])
	pause_hud.chosen.connect(_on_pause_chosen)
	backpack = Backpack.new()
	backpack_hud = BackpackHud.new()
	add_child(backpack_hud)
	backpack_hud.setup(backpack, GameState.inventory, config["backpack_hud"])
	backpack_hud.open_handler = open_backpack
	backpack_hud.notebook_open_handler = open_notebook
	backpack_hud.close_requested.connect(close_backpack)
	ground_items = GroundItems.new()
	ground_items.setup(config["ground_items"], terrain.height_at)
	add_child(ground_items)
	backpack_hud.drop_handler = drop_item
	ending_hud = EndingHud.new()
	add_child(ending_hud)
	ending_hud.setup(ending)
	var rewards: Dictionary = config["decoy_rewards"]
	reward_table = RewardTable.new(rewards["table"], Content.items)
	if not reward_table.is_valid():
		push_error("%s in foraging.decoy_rewards of %s: reward decoys will give nothing" % [reward_table.problem, GameState.game_id])
	reward_label_config = rewards["floating_label"]
	decoy_gore = DecoyGore.new()
	var gore_problem: String = DecoyGore.problem_with(config["plants"]["kinds"], config.get("decoy_gore"))
	if gore_problem == "":
		gore_table = config["decoy_gore"]
	else:
		push_error("%s in foraging.decoy_gore of %s: harm decoys will play no gore" % [gore_problem, GameState.game_id])
	reward_rng.randomize()
	GameState.begin_scene("foraging")  # a death restores the hearts held now
	_add_debug_notes()  # after the snapshot: a note gained "in the scene" is lost on a death
	var colors := {"nestor": NESTOR_COLOR, "fernanda": FERNANDA_COLOR}
	for id in GameState.TRAVELERS:
		var traveler := Traveler.new()
		$Travelers.add_child(traveler)
		traveler.setup(id.capitalize(), colors[id])
		traveler.bounds = walk_bounds()
		traveler.near_limit = near_limit_at
		var start: Array = config["start"][id]
		traveler.global_position = Vector3(float(start[0]), terrain.height_at(float(start[0])), float(start[1]))
		travelers[id] = traveler
	player = travelers[GameState.controlled]
	partner = travelers[GameState.partner_of(GameState.controlled)]
	camera.rotation_degrees = Vector3(-CAMERA_PITCH_DEG, 0.0, 0.0)
	update_camera(0.0, true)
	for t in travelers.values():  # settle onto the ground before the first frame
		for i in 10:
			t.drive(Vector2.ZERO, 1.0 / 60.0)
	revive_config = Content.rules["revive"]
	revive = Revive.new(revive_config)
	revive_view = ReviveView.new()
	add_child(revive_view)
	revive_view.setup(revive_config)
	GameState.traveler_downed.connect(_on_traveler_downed)
	_sync_downed()  # the hearts may already hold a downed traveler (a pending bank)
	evaluate_stuck("scene start")


func _exit_tree() -> void:
	if GameState.traveler_downed.is_connected(_on_traveler_downed):
		GameState.traveler_downed.disconnect(_on_traveler_downed)
	if (spelling_hud != null and spelling_hud.is_open()) or (pause_menu != null and pause_menu.is_open) or (backpack != null and backpack.is_open):  # never leave the tree paused behind
		get_tree().paused = false


func _process(delta: float) -> void:
	tick_gore(delta)
	tick_beat(delta)
	if DisplayServer.get_name() != "headless":
		update_hover(get_viewport().get_mouse_position(), delta)


func _physics_process(delta: float) -> void:
	step(InputPrompts.walk_vector(1), delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# Only reached when no view took this Esc (the spelling view and the others close on it themselves).
		open_pause_menu()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click(event.position)
	elif event.is_action_pressed("p1_pick") or event.is_action_pressed("p2_pick"):  # no echo: holding the key picks once
		pick_nearest()
		get_viewport().set_input_as_handled()


## One tick of the map. Public so tests and the capture scene can drive it
## without a keyboard.
func step(input: Vector2, delta: float) -> void:
	var walk := input
	if discovery_hud.word_select.is_open():
		if picks_allowed():
			walk = Vector2.ZERO  # the movement keys only move the highlight
			picking.cancel_walk()
		else:
			discovery_hud.close_word_select()  # a death, a restart or the exit took over
	if not input.is_zero_approx() or not picks_allowed():
		picking.cancel_walk()  # the keys take over
	elif picking.is_walking():
		walk = _walk_step(delta)
	if not restarting and not pause_menu.is_open and not backpack.is_open and not is_gore_playing() and exit_state == "" and not discovery_hud.word_select.is_open():  # the last second, the kill, the gore, the death beat, the menus and the exit: nobody walks
		if not GameState.is_downed(GameState.controlled):
			player.drive(walk, delta)
		if not GameState.is_downed(GameState.partner_of(GameState.controlled)):
			partner.follow(player.global_position, PARTNER_STOP_DISTANCE, delta)
		_tick_revive(delta)
	_sync_downed()
	update_camera(delta)
	update_prop_fade(delta)
	_grow_spares(delta)
	_update_reach(delta)
	var spots: Array[Vector2] = []
	for id in travelers:
		if not GameState.is_downed(id):  # a downed traveler discovers nothing
			spots.append(Vector2(travelers[id].global_position.x, travelers[id].global_position.z))
	discovery.update(spots, delta)
	discovery_hud.refresh()
	basket_hud.refresh(delta)
	_tick_stuck(delta)
	_tick_ending(delta)


## False while restarting, while the pause menu or the backpack is open, while a
## gore beat plays, once the exit has been entered, or when the traveler being controlled is
## downed (a downed one cannot pick, spell or open the backpack). The spelling
## view, both menus and the click-walk ask this too.
func picks_allowed() -> bool:
	if restarting or pause_menu.is_open or backpack.is_open or is_gore_playing() or exit_state != "":
		return false
	return not GameState.is_downed(GameState.controlled)


## Opens the spelling view for a discovered word and pauses the map. False if
## the word cannot be opened: restarting, a traveler is dead, the view is up
## already (or showing a failure), the word is done or not a target.
func open_spelling(id: String) -> bool:
	discovery_hud.close_word_select()  # a click or a confirm both end keyboard selection
	if spelling_hud.is_open() or not spelling.open(id, picks_allowed()):
		return false
	picking.cancel_walk()
	basket_hud.refresh(basket_hud.POP_TIME)  # tiles still popping in finish, as the map stops
	_tip_plant = null  # a hover name would stay frozen on screen
	_tooltip.visible = false
	spelling_hud.show_word(id)
	_refresh_stuck_hud(true)  # the view covers the number
	get_tree().paused = true
	return true


## True if E may open word selection now: nothing is paused or open over the map
## and picks are allowed (not restarting, dead, in a gore beat or leaving).
func _word_select_allowed() -> bool:
	return not get_tree().paused and not spelling_hud.is_open() and not pause_menu.is_open \
			and not backpack.is_open and picks_allowed() and _dim == null and kill == null


func _on_spelling_changed() -> void:
	basket_hud.refresh(0.0)
	discovery_hud.refresh()


## The view went away (closed, finished, or the failure flash ended): play on.
func _on_spelling_closed() -> void:
	get_tree().paused = false
	_spawn_spares()
	var result: Dictionary = damage.settle()
	if result["failures"] > 0:
		_play_hits()
		if result["died"]:
			begin_death_beat()
	evaluate_stuck("spelling closed")  # after the spares and the damage have settled


## A syllable failed: the damage waits until the view has closed.
func _on_syllable_failed(_word_id: String, _block_index: int, _letters: Array) -> void:
	damage.queue_failure()
	spares.queue_failure()


## Placeholder gore on both travelers: a blood burst and a red flash, the
## second traveler's about gore.stagger seconds after the first.
func _play_hits() -> void:
	HitFx.play_hits(self, GameState.TRAVELERS, gore, _hit)


func _hit(id: String, strength: float = 1.0, tint_time: float = -1.0) -> void:
	HitFx.hit(self, travelers[id], gore, strength, tint_time)


func _gore_color(key: String) -> Color:
	return HitFx.color(gore, key)


## A short spray of dark red droplets at a world position; `strength` scales
## how many there are and how hard they fly (1 is the placeholder gore of 6b).
func _blood(at: Vector3, strength: float = 1.0) -> CPUParticles3D:
	return HitFx.blood(self, gore, at, strength)


# ---- Downed travelers and reviving them (Prompt 9b-iv) ----

func _flat_positions() -> Dictionary:
	var flat := {}
	for id in travelers:
		flat[id] = Vector2(travelers[id].global_position.x, travelers[id].global_position.z)
	return flat


func _world_positions() -> Dictionary:
	var world := {}
	for id in travelers:
		world[id] = travelers[id].global_position
	return world


func _on_traveler_downed(_id: String, _injury: String) -> void:
	_sync_downed()


## Puts every body in the pose its hearts say (lying at 0, upright above), and hands control
## to the partner when the controlled traveler is downed and the partner is not. Waits while
## a decoy's gore beat plays on the picker, and leaves the monster's own knock-down alone.
func _sync_downed() -> void:
	if travelers.is_empty() or is_gore_playing() or kill != null:
		return
	for id in travelers:
		ReviveView.pose(travelers[id], GameState.is_downed(id), revive_config)
	var who := Revive.controller()
	if who != GameState.controlled:
		GameState.controlled = who
		player = travelers[who]
		partner = travelers[GameState.partner_of(who)]
		picking.cancel_walk()


## The pick action with a downed traveler in range: starts the revive channel, or shows the
## no-item note. "none" if nobody downed is in range (nothing was done).
func press_revive() -> String:
	return revive.press(GameState.controlled, _flat_positions())


## One tick of the revive channel and the bleed-out clocks (only while the map runs).
func _tick_revive(delta: float) -> void:
	for event in revive.tick(delta, GameState.controlled, _flat_positions()):
		match event["event"]:
			"revived":
				ReviveView.pose(travelers[event["id"]], false, revive_config)
				var item_name := String(Content.item(String(event["item"]))["name_ko"])
				FloatLabel.make(self, "-1 %s" % item_name, travelers[event["id"]].global_position + Vector3(0.0, float(word_rewards["label_height"]), 0.0), reward_label_config)
			"bled_out":
				begin_death_beat()


## Both travelers are downed: from now on nothing can be picked, walked to or
## opened, the screen dims, and when gore.death_beat seconds have passed the
## scene restarts. Does nothing if the beat is already playing.
func begin_death_beat() -> void:
	if _dim != null:  # the beat has begun (restarting may be set before, by the monster)
		return
	Music.death_fade()
	_cancel_gore()  # (a lethal pick waits for its gore to end first, so this only drops a stray beat)
	restarting = true
	_abandon_stuck()
	_beat_left = float(gore["death_beat"])
	picking.cancel_walk()
	_dim = HitFx.make_dim(self)
	death_beat_started.emit()


func is_death_beat_playing() -> bool:
	return _beat_left >= 0.0


## Advances the death beat (a no-op otherwise). Public so tests and the capture
## scene can drive it without waiting.
func tick_beat(delta: float) -> void:
	if _beat_left < 0.0:
		return
	_beat_left -= delta
	_dim.color.a = HitFx.dim_alpha(gore, _beat_left)
	if _beat_left <= 0.0:
		_beat_left = -1.0
		_restart()


## The end of the beat: the hearts and DDEOK go back to what the scene began
## with, and the scene is reloaded, which clears the basket, the discovery list
## and the spelling progress. (A map that is not the current scene, as in the
## tests, only restores GameState and announces `restarted`.)
func _restart() -> void:
	_cancel_gore()
	_abandon_stuck()
	_clear_ending()  # the note is loot, and a bank waiting for the next scene is not wanted
	GameState.restart_scene()
	if ground_items != null:
		ground_items.clear()
	if backpack != null:  # no selection, question or message carries into the new scene
		backpack.reset()
		backpack_hud.refresh()
	restarted.emit()
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


## A left click at a screen point. If it is on a plant that still has its
## letter, the player walks to it (a later click retargets). Uses the hover's
## plant_at(). Returns true if a walk started.
func click(screen_pos: Vector2) -> bool:
	if not picks_allowed():
		return false
	var plant := plant_at(screen_pos)
	if plant != null:
		return picking.start_walk(plants.find(plant))
	var pile := pile_at(screen_pos)
	return pile != null and picking.start_walk_pile(piles.find(pile))


## Space: picks the nearest plant in reach that still has its letter, at once,
## and cancels any click-walk. Returns true if something was picked.
func pick_nearest() -> bool:
	picking.cancel_walk()
	if not picks_allowed():
		return false
	if press_revive() != "none":  # a downed traveler in range comes first
		return true
	var spot := Vector2(player.global_position.x, player.global_position.z)
	var dropped := _ground_target(spot)
	if dropped >= 0:
		return not pick_ground(dropped).is_empty()
	var target: Dictionary = picking.nearest_target(spot)
	if target["type"] == "":
		return false
	match target["type"]:
		"pile":
			pick_pile(piles[target["index"]])
		"note":
			pick_note()
		_:
			pick_plant(plants[target["index"]])
	return true


## The dropped item Space would take from `spot`, or -1: the nearest one within pick_radius,
## if no plant or pile is nearer (it wins a tie). The landed exit note in reach comes first.
func _ground_target(spot: Vector2) -> int:
	var index: int = ground_items.nearest(spot, picking.pick_radius)
	if index < 0 or picking.is_note_in_reach(spot):
		return -1
	var distance: float = spot.distance_to(ground_items.spot_of(index))
	var plant: int = picking.nearest_pickable(spot)
	if plant >= 0 and spot.distance_to(picking.spot_of(plant)) < distance:
		return -1
	var pile: int = picking.nearest_pile(spot)
	if pile >= 0 and spot.distance_to(picking.pile_spot(pile)) < distance:
		return -1
	return index


## One item from the backpack lands by the controlled traveler's feet, inside the walk limits.
## `uses` is a tool's uses left. False if the item is unknown.
func drop_item(item_id: String, uses := -1) -> bool:
	var spot: Vector2 = ground_items.landing_spot(Vector2(player.global_position.x, player.global_position.z))
	var box := walk_bounds()
	spot.x = clampf(spot.x, box.position.x, box.end.x)
	spot.y = minf(clampf(spot.y, box.position.y, box.end.y), near_limit_at(spot.x))
	return ground_items.drop(item_id, spot, uses) >= 0


## A dropped item goes back to the bag (a tool onto the belt with the uses it had, not
## equipped), with a floating "+1 쌍화탕". {} if picks are not allowed now; else {"item"}.
func pick_ground(index: int) -> Dictionary:
	if not picks_allowed() or index < 0 or index >= ground_items.count():
		return {}
	var at: Vector3 = ground_items.node_of(index).global_position
	var entry: Dictionary = ground_items.take(index)
	var item_id := String(entry["id"])
	if String(Content.item(item_id).get("kind", "")) == "tool":
		GameState.tools.add(item_id, int(entry["uses"]))
	else:
		GameState.inventory.add(item_id)
	_float_label("+1 %s" % GroundItems.name_of(item_id), at + Vector3(0.0, float(word_rewards["label_height"]) - 1.0, 0.0))
	return {"item": item_id}


## The player's reach: flashes the name of each plant it walks up to (the
## partner never does) and keeps the ring on the nearest pickable plant.
func _update_reach(delta: float) -> void:
	var spot := Vector2(player.global_position.x, player.global_position.z)
	revive_view.refresh(revive, GameState.controlled, _world_positions(), terrain.height_at)
	if revive.downed_near(GameState.controlled, _flat_positions()) != "":  # the revive ring takes over
		_ring.visible = false
		return
	var entered: Array[int] = picking.entered_reach(spot)
	if not entered.is_empty():
		_start_tooltip(plants[entered[entered.size() - 1]], false)
	_ring_time += delta
	var target: Dictionary = picking.nearest_target(spot)
	var dropped := _ground_target(spot)
	if dropped >= 0:
		target = {"type": "ground", "index": dropped}
	_ring.visible = target["type"] != ""
	if target["type"] != "":
		var plant: Node3D
		match target["type"]:
			"ground":
				plant = ground_items.node_of(dropped)
			"pile":
				plant = piles[target["index"]]
			"note":
				plant = note_node
			_:
				plant = plants[target["index"]]
		if plant != _ring_plant:
			_ring_plant = plant
			_ring.mesh = _ring_mesh(plant.global_position)
		_ring.global_position = plant.global_position
		_ring_material.albedo_color.a = picking.ring_alpha_at(_ring_time)


## The ring's mesh: an annulus of the same size for every plant, its height
## following the ground along x so a slope never hides part of it.
func _ring_mesh(centre: Vector3) -> ArrayMesh:
	var outer: float = picking.ring_radius()
	var inner := maxf(outer - picking.ring_width, 0.0)
	return ReachRing.mesh(outer, inner, centre, terrain.height_at)


func _build_ring() -> void:
	var made: Array = ReachRing.make(picking)
	_ring = made[0]
	_ring_material = made[1]
	add_child(_ring)


## One tick of a click-to-walk: the direction to walk, and the pick on arrival.
func _walk_step(delta: float) -> Vector2:
	var to_pile: bool = picking.walk_pile >= 0
	var plant: Node3D = piles[picking.walk_pile] if to_pile else plants[picking.walk_target]
	var to := Vector2(plant.global_position.x - player.global_position.x, plant.global_position.z - player.global_position.z)
	match picking.walk_update(to.length(), delta):
		"arrived":
			if to_pile:
				pick_pile(plant)
			else:
				pick_plant(plant)
		"walking":
			return to.normalized()
	return Vector2.ZERO


## Takes a plant's letter: a target's goes to the basket, a decoy's vanishes in
## steam. Does nothing if it is gone already or picks are not allowed.
func pick_plant(plant: Node3D) -> void:
	var result: Dictionary = picking.pick(plants.find(plant), picks_allowed())
	if result["result"] == "none":
		return
	var at: Vector3 = plant.letter_position()
	plant.take_letter()
	if result["result"] == "basket":
		basket_hud.refresh(0.0)
		evaluate_stuck("pick")
	else:
		_puff(at)
		_play_tsss()
		match plant.kind:
			"decoy_reward":
				_give_reward(at)
			"decoy_harm":
				_harm_picker(plant)


## A reward decoy was picked: rolls the table, puts the item in the backpack and
## floats "+1 Name 이름" up from the plant. Nothing if the table is bad.
func _give_reward(at: Vector3) -> Dictionary:
	var won: Dictionary = reward_table.roll(reward_rng)
	if won.is_empty() or not GameState.inventory.add(won["item"], won["count"]):
		return {}
	var item: Dictionary = Content.item(won["item"])
	var text := "+%d %s" % [won["count"], item["name_en"]]
	if String(item.get("name_ko", "")) != "" and item["name_ko"] != item["name_en"]:
		text += " " + String(item["name_ko"])
	_float_label(text, at)
	return won


## A target word was finished: `word_reward_count` of its plant item go into the
## backpack and "+2 고사리" floats up from the player's traveler (the one who spelled
## it), in the floating-label style of the reward decoys. Nothing for a word with no
## item in foraging.word_rewards. Review and bonus words alike.
func _on_word_completed(word_id: String) -> void:
	var item_id := String(word_rewards.get("item_by_word", {}).get(word_id, ""))
	var count := int(word_rewards.get("word_reward_count", 0))
	if item_id != "" and count >= 1 and GameState.inventory.add(item_id, count):
		var at: Vector3 = player.global_position + Vector3(0.0, float(word_rewards["label_height"]), 0.0)
		_float_label("+%d %s" % [count, String(Content.item(item_id)["name_ko"])], at)
	if spelling.all_done():  # the sixth word, whichever order they came in
		_open_exit()


## The --debug-notes user argument (or the test override): every note of
## data/notes/*.json goes into the backpack, after the scene-start snapshot, so a death
## removes them and the next scene start adds them again. Prints one line when active.
func _add_debug_notes() -> void:
	if not debug_notes_override and not NotebookLogic.debug_notes_from_args(OS.get_cmdline_user_args()):
		return
	for id in Content.notes:
		GameState.inventory.add(id)
	print("%s: %d note(s) added to the backpack" % [NotebookLogic.DEBUG_ARG, Content.notes.size()])


## A short label that rises from a world position and fades (Label3D, like the letters).
func _float_label(text: String, at: Vector3) -> Label3D:
	return FloatLabel.make(self, text, at, reward_label_config)


## A harm decoy was picked: the picker (and only the picker) loses `harm_units`
## half-units (the same for every kind), the hearts HUD updates, then the kind's gore
## beat plays on the picker. A lethal pick does not start the death beat here: it waits
## until the gore has ended (tick_gore). Without a usable gore beat (bad data) the
## death starts at once, as before.
func _harm_picker(plant: Node3D) -> void:
	var kind: Dictionary = _kinds[plant.kind_id]
	var units := harm_units
	var lethal := units > 0 and GameState.damage_units(GameState.controlled, units, String(kind.get("injury", "")))
	var id := String(kind.get("gore", ""))
	if gore_table.has(id) and decoy_gore.start(id, GameState.controlled, gore_table[id]):
		_begin_gore(id, lethal)
	elif lethal:
		begin_death_beat()


## The gore beat starts on the picker: the countdown and its music stand still,
## a click-walk is dropped and the shapes are built.
func _begin_gore(id: String, lethal: bool) -> void:
	_gore_lethal = lethal
	if lethal:
		Music.death_fade()
	picking.cancel_walk()
	_tip_plant = null  # a hover name would stay frozen on screen
	_tooltip.visible = false
	countdown.paused = true
	_silence_music(true)
	_gore_fx = DecoyGoreFx.new()
	add_child(_gore_fx)
	var extras := {
		"caption": DecoyGore.caption(gore_table, id), "caption_style": gore_table.get("caption_style", {}),
		"bounds": walk_bounds(), "walkable": _gore_walkable, "ground": terrain.height_at,
	}
	_gore_fx.setup(travelers[decoy_gore.who], id, gore_table[id], _blood, _gore_color("tint_color"), extras)


## True if a traveler may stand at (x, z) in a gore beat: inside the walk limits and clear of
## every prop and tree (their boxes plus the traveler's radius).
func _gore_walkable(spot: Vector2) -> bool:
	if not walk_bounds().has_point(spot) or spot.y > near_limit_at(spot.x):
		return false
	for neighbour in range(floori(spot.x / FADE_CELL) - 1, floori(spot.x / FADE_CELL) + 2):
		for prop in _props_by_cell.get(neighbour, []):
			var box: AABB = prop.bounds
			if Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(Traveler.RADIUS).has_point(spot):
				return false
	return true


func is_gore_playing() -> bool:
	return decoy_gore != null and (decoy_gore.active or _death_pending)


## Advances the gore beat (a no-op otherwise); public so tests and the capture
## scene can drive it. When the beat ends its shapes go and the picker is as before;
## a lethal pick's death beat then starts on the NEXT call, never on the same tick.
func tick_gore(delta: float) -> void:
	if _death_pending:
		_death_pending = false
		begin_death_beat()
		return
	if decoy_gore == null or not decoy_gore.active:
		return
	_gore_fx.advance(delta, decoy_gore.build_up())
	for event in decoy_gore.tick(delta):
		match event:
			"pop":
				_gore_fx.pop()
			"done":
				_end_gore()
				_sync_downed()  # the picker may have been downed by this pick
				_death_pending = _gore_lethal
				_gore_lethal = false
				if not _death_pending:
					countdown.paused = spelling_hud.is_open() or pause_menu.is_open or backpack.is_open
					_silence_music(false)


## Drops the shapes and puts the picker back exactly as it was.
func _end_gore() -> void:
	if _gore_fx != null and is_instance_valid(_gore_fx):
		_gore_fx.finish()
	_gore_fx = null


## The scene is dying or restarting: whatever beat is playing leaves nothing behind.
func _cancel_gore() -> void:
	var was_playing: bool = decoy_gore != null and decoy_gore.active
	if decoy_gore != null:
		decoy_gore.cancel()
	_end_gore()
	_gore_lethal = false
	_death_pending = false
	if was_playing:
		countdown.paused = false
		_silence_music(false)


## A one-shot puff of grey-white steam at a world position.
func _puff(at: Vector3) -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	steam.one_shot = true
	steam.emitting = true
	steam.amount = 24
	steam.lifetime = picking.steam_duration
	steam.explosiveness = 0.6
	steam.direction = Vector3.UP
	steam.spread = 35.0
	steam.initial_velocity_min = 0.6
	steam.initial_velocity_max = 1.4
	steam.gravity = Vector3(0.0, 0.4, 0.0)  # steam rises
	steam.scale_amount_min = 1.0
	steam.scale_amount_max = 1.9
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	steam.color = picking.steam_color
	steam.color_ramp = fade
	var ball := SphereMesh.new()
	ball.radius = 0.22
	ball.height = 0.44
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	ball.material = material
	steam.mesh = ball
	var cleanup := Timer.new()  # frees the puff once its particles are gone
	cleanup.wait_time = picking.steam_duration * 2.0
	cleanup.one_shot = true
	cleanup.autostart = true
	cleanup.timeout.connect(steam.queue_free)
	steam.add_child(cleanup)
	add_child(steam)
	steam.global_position = at
	return steam


## The placeholder "tsss". Skipped when there is no audio output (headless).
func _play_tsss() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _steam_stream == null:
		_steam_stream = SteamSound.make()
	var player_node := AudioStreamPlayer.new()
	player_node.stream = _steam_stream
	player_node.bus = Settings.BUS_SFX
	player_node.finished.connect(player_node.queue_free)
	add_child(player_node)
	player_node.play()


## The outer box a traveler's feet may stand in, over (x, z): the stage along x
## and at the far end, and the whole near apron toward the camera. How far toward
## the camera depends on x, see near_limit_at().
func walk_bounds() -> Rect2:
	var far := -stage_depth / 2.0 + TRAVELER_MARGIN
	return Rect2(Vector2(TRAVELER_MARGIN, far), Vector2(stage_width - 2.0 * TRAVELER_MARGIN, ground_rect.end.y - far))


## The z of the bottom edge of the screen at the player's column when the player
## stands at x and the camera has settled: the ground's near edge, pulled back by
## the camera's clamp (see _near_shift()).
func near_edge_at(x: float) -> float:
	var half_width := camera_half_width()
	var aim_x := _clamp_axis(x, ground_rect.position.x + half_width, ground_rect.end.x - half_width)
	return ground_rect.end.y - _near_shift(aim_x, terrain.height_at(x))


## The farthest toward the camera a traveler's feet may stand at x: the bottom
## edge of the screen less the data margin (walk_limit.near_margin).
func near_limit_at(x: float) -> float:
	return near_edge_at(x) - near_margin


## How far the camera must stop short of the ground's near edge. The screen's
## bottom row meets ground that is higher than the aim's further toward the camera
## (by the rise over tan(pitch)), so on a slope the view's bottom corner would
## otherwise run past the edge into the sky.
func _near_shift(aim_x: float, aim_height: float) -> float:
	var half_width := camera_half_width()
	var rise := 0.0
	for i in NEAR_SAMPLES + 1:
		var x := aim_x - half_width + 2.0 * half_width * i / NEAR_SAMPLES
		rise = maxf(rise, terrain.height_at(x) - aim_height)
	return rise / tan(deg_to_rad(CAMERA_PITCH_DEG))


## Half the width, in metres, the orthographic camera shows.
func camera_half_width() -> float:
	var size := get_viewport().get_visible_rect().size
	return camera.size * (size.x / size.y) / 2.0


## Half the depth, in metres of ground, the tilted camera shows.
func camera_half_depth() -> float:
	return camera.size / (2.0 * sin(deg_to_rad(CAMERA_PITCH_DEG)))


## Follows the player in x, z and height. The camera aims at a point on the ground;
## clamp_aim() keeps the view over ground (or backdrop, at the far edge).
func update_camera(delta: float, snap: bool = false) -> void:
	var pitch := deg_to_rad(CAMERA_PITCH_DEG)
	var aim := Vector2(camera.global_position.x, camera.global_position.z - CAMERA_DISTANCE * cos(pitch))
	var target := Vector2(player.global_position.x, player.global_position.z - CAMERA_LEAD)
	aim = target if snap else aim.lerp(target, 1.0 - exp(-CAMERA_FOLLOW_RATE * delta))
	var height := player.global_position.y
	_aim_height = height if snap else lerpf(_aim_height, height, 1.0 - exp(-CAMERA_FOLLOW_RATE * delta))
	aim = clamp_aim(aim)
	camera.global_position = Vector3(aim.x, _aim_height + CAMERA_DISTANCE * sin(pitch), aim.y + CAMERA_DISTANCE * cos(pitch))


## The view must not pass the ground's left, right and near edges. The far
## end is open on purpose: the backdrop ridge stands against the sky there. Uses
## the camera's current aim height, so call it after updating that.
func clamp_aim(aim: Vector2) -> Vector2:
	var half := Vector2(camera_half_width(), camera_half_depth())
	var x := _clamp_axis(aim.x, ground_rect.position.x + half.x, ground_rect.end.x - half.x)
	return Vector2(x, _clamp_axis(aim.y, -INF, ground_rect.end.y - half.y - _near_shift(x, _aim_height)))


## Clamps, or centres if the range is empty (the view is bigger than the ground).
func _clamp_axis(value: float, low: float, high: float) -> float:
	return (low + high) / 2.0 if low > high else clampf(value, low, high)


## The zone a given x is in (the first or last zone for the apron beyond).
func zone_at(x: float) -> Dictionary:
	for zone in zones:
		if x < float(zone["x"][1]):
			return zone
	return zones[zones.size() - 1]


func _zone_color(zone: Dictionary) -> Color:
	var t: Array = zone["tint"]
	return Color(t[0], t[1], t[2])


## The ground as strips along x, flat across z. Vertices are not shared so
## each strip takes its zone's tint; normals come from the height curve so the
## shading is smooth across the strips.
func _build_ground() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z_near := ground_rect.end.y
	var z_far := ground_rect.position.y
	var count := ceili(ground_rect.size.x / GROUND_STEP)
	var step := ground_rect.size.x / count
	for i in count:
		var x0 := ground_rect.position.x + i * step
		var x1 := x0 + step
		var color := _zone_color(zone_at((x0 + x1) / 2.0))
		var corners := [Vector3(x0, terrain.height_at(x0), z_far), Vector3(x1, terrain.height_at(x1), z_far),
				Vector3(x1, terrain.height_at(x1), z_near), Vector3(x0, terrain.height_at(x0), z_near)]
		for index in [0, 1, 2, 0, 2, 3]:
			var corner: Vector3 = corners[index]
			surface.set_color(color)
			surface.set_normal(Vector3(-terrain.slope_at(corner.x), 1.0, 0.0).normalized())
			surface.add_vertex(corner)
	var mesh := surface.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.material_override = material
	$Ground.add_child(ground)
	# A height map collides much more cleanly with a capsule than the mesh's
	# long skinny triangles would. Same grid as the mesh along x.
	var columns := count + 1
	var rows := ceili(ground_rect.size.y / GROUND_STEP) + 1
	var heights := PackedFloat32Array()
	heights.resize(columns * rows)
	for column in columns:
		var h := terrain.height_at(ground_rect.position.x + column * step)
		for row in rows:
			heights[row * columns + column] = h
	var height_map := HeightMapShape3D.new()
	height_map.map_width = columns
	height_map.map_depth = rows
	height_map.map_data = heights
	var shape := CollisionShape3D.new()
	shape.shape = height_map
	# The shape has one unit between samples; scale it to the real spacing.
	shape.scale = Vector3(step, 1.0, ground_rect.size.y / (rows - 1))
	var centre := ground_rect.get_center()
	shape.position = Vector3(centre.x, 0.0, centre.y)
	var body := StaticBody3D.new()
	body.add_child(shape)
	$Ground.add_child(body)


## The plants: each entry of "placed" is one plant at a fixed position (height
## from the terrain). A target carries one letter of its name, a decoy none.
func _build_plants(plants_data: Dictionary, data_placed: Dictionary) -> void:
	for kind in plants_data["kinds"]:
		_kinds[kind["id"]] = kind
	for entry in plants_data["placed"]:
		_add_plant(_kinds[entry["kind"]], String(entry.get("letter", "")), float(entry["x"]), float(entry["z"]), String(entry.get("outcome", "")))
	# Props are dressed around the plants as the data places them, whatever the roll
	# gave the decoys, so the rocks and trees are the same at every start.
	for entry in data_placed["placed"]:
		keep_out.append(Vector2(float(entry["x"]), float(entry["z"])))
	# ...and around every spot a decoy or a chaos pile can be rolled to, so no prop
	# ever stands on one (the pools are in the data, not in the roll).
	var config: Dictionary = Content.mountain(GameState.game_id).get("foraging", {})
	for slot in config.get("decoy_placement", {}).get("slots", []):
		slot_keep_out.append(Vector2(float(slot[0]), float(slot[1])))
	for slot in config.get("chaos_piles", {}).get("slots", []):
		slot_keep_out.append(Vector2(float(slot[0]), float(slot[1])))


## One plant of a kind at (x, z), on the ground; also used for the spares.
func _add_plant(kind: Dictionary, letter: String, x: float, z: float, outcome: String = "") -> Node3D:
	var plant := Plant.new()
	plant.setup(kind, letter, outcome)
	plant.position = Vector3(x, terrain.height_at(x), z)
	$Plants.add_child(plant)
	plants.append(plant)
	return plant


## The placement seed of this scene start: `seed_override` (tests), else the
## --placement-seed=N user argument, else a new random one. Prints it in one line.
func _choose_seed() -> void:
	var found := false
	if seed_override >= 0:
		placement_seed = seed_override
		found = true
	else:
		var arg := DecoyPlacement.seed_from_args(OS.get_cmdline_user_args())
		if arg["problem"] != "":
			push_error("%s: --placement-seed ignored, the layout is random" % arg["problem"])
		if arg["found"]:
			placement_seed = arg["seed"]
			found = true
	if not found:
		placement_rng.randomize()
		placement_seed = placement_rng.seed
	placement_rng.seed = placement_seed
	pile_rng.seed = DecoyPlacement.derive_seed(placement_seed, 1)
	placement_rolls += 1
	print("placement_seed=%d" % placement_seed)


## Rolls the decoys (count, kinds, slots, outcomes, letters) and returns foraging.plants
## with them in place. Bad data is reported and the data's own decoys (the fallback) are used.
func _roll_decoys(config: Dictionary) -> Dictionary:
	_choose_seed()
	var plants_data: Dictionary = config["plants"]
	decoy_placement = DecoyPlacement.new(config.get("decoy_placement", {}), plants_data["kinds"], plants_data["placed"], _fixed_points(config, plants_data), _scenery(config), _starts(config), stage_depth / 2.0, stage_width, DecoyPlacement.target_jamo(plants_data["kinds"]))
	harm_units = decoy_placement.damage_units
	if not decoy_placement.is_valid():
		push_error("%s in foraging.decoy_placement of %s: the decoys stand at their fixed positions" % [decoy_placement.problem, GameState.game_id])
	if legacy_layout:
		layout = {"decoys": decoy_placement.fallback_decoys(LEGACY_OUTCOMES), "source": "legacy", "attempts": 0}
	else:
		layout = decoy_placement.choose(placement_rng)
	return decoy_placement.apply(plants_data, layout["decoys"])


func _is_target(plants_data: Dictionary, kind_id: String) -> bool:
	for kind in plants_data["kinds"]:
		if kind["id"] == kind_id:
			return kind["kind"] == "target"
	return false


func _starts(config: Dictionary) -> Array[Vector2]:
	var starts: Array[Vector2] = []
	for id in GameState.TRAVELERS:
		starts.append(Vector2(float(config["start"][id][0]), float(config["start"][id][1])))
	return starts


func _scenery(config: Dictionary) -> Array[Vector2]:
	var trees: Array[Vector2] = []
	for pos in config["scenery"]["gusangnamu"]["positions"]:
		trees.append(Vector2(float(pos[0]), float(pos[1])))
	return trees


## The target plants, then the spare slots: the points that never move.
func _target_points(plants_data: Dictionary) -> Array[Vector2]:
	var targets: Array[Vector2] = []
	for entry in plants_data["placed"]:
		if _is_target(plants_data, entry["kind"]):
			targets.append(Vector2(float(entry["x"]), float(entry["z"])))
	return targets


func _fixed_points(config: Dictionary, plants_data: Dictionary) -> Array[Vector2]:
	var fixed := _target_points(plants_data)
	for id in config["spares"]["slots"]:
		fixed.append(Vector2(float(config["spares"]["slots"][id][0]), float(config["spares"]["slots"][id][1])))
	return fixed


## The chaos DDEOK piles of this scene start, from pile_rng: one node per pile and an
## entry in Picking. A bad table or slot list is reported and no pile appears.
func _build_piles(config: Dictionary, plants_data: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Piles"
	add_child(root)
	chaos_piles = ChaosPiles.new(config.get("chaos_piles", {}), _target_points(plants_data), _fixed_points(config, plants_data), decoy_placement.slots, _scenery(config), _starts(config), zones, stage_depth / 2.0, Content.items)
	if not chaos_piles.is_valid():
		push_error("%s in foraging.chaos_piles of %s: no piles will appear" % [chaos_piles.problem, GameState.game_id])
	if legacy_layout:
		return
	var plant_spots: Array[Vector2] = []
	for entry in plants_data["placed"]:
		plant_spots.append(Vector2(float(entry["x"]), float(entry["z"])))
	pile_roll = chaos_piles.roll(pile_rng, plant_spots, _starts(config))
	var icon := String(Content.item(chaos_piles.item_id).get("icon", ""))
	for order in pile_roll:
		var spot: Vector2 = order["spot"]
		var pile := Pile.new()
		pile.setup(int(order["amount"]), icon)
		pile.position = Vector3(spot.x, terrain.height_at(spot.x), spot.y)
		root.add_child(pile)
		piles.append(pile)
		picking.add_pile(spot, int(order["amount"]))


## Takes a chaos pile: its DDEOK goes into the backpack, the pile is gone and
## "+3 DDEOK" floats up from it. No steam, no damage. Does nothing if it is gone
## already or picks are not allowed.
func pick_pile(pile: Node3D) -> void:
	var index := piles.find(pile)
	var result: Dictionary = picking.pick_pile(index, picks_allowed())
	if result["result"] == "none":
		return
	var at: Vector3 = pile.global_position
	piles[index] = null
	pile.get_parent().remove_child(pile)
	pile.queue_free()
	var id: String = chaos_piles.item_id
	if GameState.inventory.add(id, int(result["amount"])):
		_float_label("+%d %s" % [result["amount"], Content.item(id)["name_en"]], at + Vector3(0.0, 0.5, 0.0))


## The chaos pile under a screen point, or null (its own physics layer).
func pile_at(screen_pos: Vector2) -> Node3D:
	var hit := _ray_hit(screen_pos, Pile.PICK_LAYER)
	return null if hit.is_empty() else (hit["collider"] as Node).get_parent() as Node3D


## Every jamo the player can still get: the basket and the letters still on
## target plants (spares included, growing or not). Decoy letters vanish when
## picked, so they never count.
func _available_letters() -> Array:
	var letters: Array = picking.basket.duplicate()
	for plant in plants:
		if plant.kind == "target" and plant.letter != "":
			letters.append(plant.letter)
	return letters


## Settles the words completed and the syllables failed since the view last
## closed: credits are banked or spent on spares of their words' kinds at their
## slots (see Spares).
func _spawn_spares() -> void:
	if not spares.has_pending():
		return
	var solved := {}
	for id in spares.word_ids():
		solved[id] = spelling.solved(id).size()
	for order in spares.settle(solved, _available_letters()):
		var spot: Vector2 = order["spot"]
		var plant := _add_plant(_kinds[order["word_id"]], order["letter"], spot.x, spot.y)
		plant.scale = Vector3.ONE * GROW_MIN_SCALE
		var index: int = picking.add_plant(order["letter"], false, spot, true)
		spare_plants.append(plant)
		_growing.append({"plant": plant, "index": index, "left": spares.grow_seconds})


## Grows each new spare from nothing to full size, then lets it be picked.
func _grow_spares(delta: float) -> void:
	for grow in _growing.duplicate():
		grow["left"] = float(grow["left"]) - delta
		var t := clampf(1.0 - float(grow["left"]) / maxf(spares.grow_seconds, 0.001), 0.0, 1.0)
		var plant: Node3D = grow["plant"]
		plant.scale = Vector3.ONE * maxf(1.0 - (1.0 - t) * (1.0 - t), GROW_MIN_SCALE)
		if t >= 1.0:
			picking.unlock(int(grow["index"]))
			_growing.erase(grow)


## 구상나무 (Korean fir): scenery only, no letters, nothing to forage.
func _build_scenery(scenery: Dictionary) -> void:
	for pos in scenery["gusangnamu"]["positions"]:
		var tree := Prop.new()
		tree.name = "Gusangnamu"
		tree.position = Vector3(float(pos[0]), terrain.height_at(float(pos[0])), float(pos[1]))
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.16
		trunk_mesh.bottom_radius = 0.22
		trunk_mesh.height = 1.0
		var trunk := Traveler.gray_mesh(trunk_mesh, Color(0.3, 0.22, 0.17))
		trunk.position.y = 0.5
		tree.add_child(trunk)
		for tier in 3:  # three stacked cones, narrowing upward
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 1.3 - 0.35 * tier
			cone.height = 1.7
			var layer := Traveler.gray_mesh(cone, Color(0.12, 0.27, 0.24).lightened(0.05 * tier))
			layer.position.y = 1.5 + 1.0 * tier
			tree.add_child(layer)
		$Scenery.add_child(tree)
		_register_prop(tree)
		keep_out.append(Vector2(float(pos[0]), float(pos[1])))


## The plant under a screen point, or null. Casts a ray from the camera at the
## plants' pick areas only.
func plant_at(screen_pos: Vector2) -> Node3D:
	var hit := _ray_hit(screen_pos, Plant.PICK_LAYER)
	if hit.is_empty():
		return null
	return (hit["collider"] as Node).get_parent() as Node3D


## The first Area3D on physics layer `layer` that a ray from the camera through a screen point meets.
func _ray_hit(screen_pos: Vector2, layer: int) -> Dictionary:
	var origin := camera.project_ray_origin(screen_pos)
	var end := origin + camera.project_ray_normal(screen_pos) * (CAMERA_DISTANCE * 3.0)
	var query := PhysicsRayQueryParameters3D.create(origin, end, 1 << (layer - 1))
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return get_world_3d().direct_space_state.intersect_ray(query)


## Drives the tooltip. `delta` is the time since the last call, so tests can use
## simulated time. A name appears when the mouse moves onto a plant (or the
## player walks into reach of one, see _start_tooltip), stays tooltip_steady_time
## seconds, then flickers (starting hidden) for tooltip_flicker_time seconds and
## is gone. The mouse brings it back only after it has left the plant and entered
## a plant again; moving straight from one plant onto another starts the new
## tooltip at once. Only one is up at a time: the latest trigger wins.
func update_hover(screen_pos: Vector2, delta: float = 0.0) -> void:
	if restarting or pause_menu.is_open or backpack.is_open or exit_state != "":  # no names in the last second, the kill, the death beat, the menus or the exit
		_hover_plant = null
		_tip_plant = null
		_tooltip.visible = false
		return
	var plant := plant_at(screen_pos)
	if plant != _hover_plant:
		_hover_plant = plant
		if plant != null:
			_start_tooltip(plant, true)
		elif _tip_by_mouse:
			_tip_plant = null
	elif _tip_plant != null:
		_hover_time += delta
	var opacity := 0.0
	if _tip_plant != null:
		var flicker := _hover_time - tooltip_steady_time
		if flicker <= 0.0:
			opacity = 1.0
		elif flicker < tooltip_flicker_time:
			opacity = 1.0 if int(flicker * tooltip_flicker_rate) % 2 == 1 else 0.0
	_tooltip.visible = opacity > 0.0
	if not _tooltip.visible:
		return
	_tooltip.modulate.a = opacity
	_tooltip.reset_size()
	var anchor := screen_pos + TOOLTIP_OFFSET
	if not _tip_by_mouse:
		anchor = camera.unproject_position(_tip_plant.global_position + Vector3(0.0, WALK_UP_TIP_LIFT, 0.0)) + TOOLTIP_OFFSET
	var room := get_viewport().get_visible_rect().size - _tooltip.size
	_tooltip.position = anchor.clamp(Vector2.ZERO, room.max(Vector2.ZERO))


## Puts a plant's name up from the start of its timings, replacing any other.
func _start_tooltip(plant: Node3D, by_mouse: bool) -> void:
	_tip_plant = plant
	_tip_by_mouse = by_mouse
	_hover_time = 0.0
	_tooltip_label.text = plant.tooltip_text()
	if not by_mouse:  # shown now, not at the next update_hover
		_tooltip.visible = true
		_tooltip.modulate.a = 1.0


func _build_tooltip() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	_tooltip = PanelContainer.new()
	_tooltip.visible = false
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label = Label.new()
	_tooltip_label.add_theme_font_size_override("font_size", 20)
	_tooltip.add_child(_tooltip_label)
	layer.add_child(_tooltip)
	add_child(layer)


## The ridge and hills behind the far edge, from the data. Each piece's base
## height is the terrain height at its x plus the piece's offset, so it always
## stands on the ground at that x. A box may sink below its base so the slope
## never shows a gap under it.
func _build_backdrop(pieces: Array) -> void:
	for piece in pieces:
		var x := float(piece["x"])
		var z := float(piece["z"])
		var size: Array = piece["size"]
		var c: Array = piece["color"]
		var color := Color(c[0], c[1], c[2])
		var base := terrain.height_at(x) + float(piece["offset"])
		var stretch := float(piece.get("stretch_x", 1.0))
		var instance: MeshInstance3D
		var top: float
		var extent: Vector3  # half-size of the world-space box
		var middle: float    # world height of the box's centre
		if piece["shape"] == "cone":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = float(size[0])
			cone.height = float(size[1])
			instance = Traveler.gray_mesh(cone, color)
			top = base + cone.height
			middle = base + cone.height / 2.0
			extent = Vector3(cone.bottom_radius * stretch, cone.height / 2.0, cone.bottom_radius)
		else:
			var box := BoxMesh.new()
			var sink := float(piece.get("sink", 0.0))
			box.size = Vector3(float(size[0]), float(size[1]) + sink, float(size[2]))
			instance = Traveler.gray_mesh(box, color)
			top = base + float(size[1])
			middle = top - box.size.y / 2.0
			extent = Vector3(box.size.x * stretch, box.size.y, box.size.z) / 2.0
		instance.scale.x = stretch
		instance.position = Vector3(x, middle, z)
		$Backdrop.add_child(instance)
		backdrop_pieces.append({
			"data": piece, "base": base, "top": top,
			"aabb": AABB(Vector3(x, middle, z) - extent, extent * 2.0),
		})


func _register_prop(prop: Node3D) -> void:
	prop.finish()
	var cell := floori(prop.bounds.get_center().x / FADE_CELL)
	if not _props_by_cell.has(cell):
		_props_by_cell[cell] = []
	_props_by_cell[cell].append(prop)


## True if `prop` stands between the camera and any sampled height of `traveler`.
## Orthographic camera: every view ray runs along the camera's own z axis.
func _covers(prop: Node3D, traveler: Node3D) -> bool:
	var toward: Vector3 = camera.global_transform.basis.z
	var box: AABB = prop.bounds.grow(Traveler.RADIUS)
	for height in FADE_SAMPLE_HEIGHTS:
		var from: Vector3 = traveler.global_position + Vector3(0.0, height, 0.0)
		if box.intersects_segment(from, from + toward * FADE_REACH) != null:
			return true
	return false


## Props covering a traveler fade to fade_opacity over fade_time seconds, and
## back to solid when they no longer do. Only the props in the x cells around
## each traveler are checked, and only props not yet solid are updated.
func update_prop_fade(delta: float) -> void:
	var covering := {}
	for traveler in travelers.values():
		var cell := floori(traveler.global_position.x / FADE_CELL)
		for neighbour in range(cell - 1, cell + 2):
			for prop in _props_by_cell.get(neighbour, []):
				if not covering.has(prop) and _covers(prop, traveler):
					covering[prop] = true
	for prop in covering:
		_fading[prop] = true
	var step := (1.0 - fade_opacity) / maxf(fade_time, 0.001) * delta
	for prop in _fading.keys():
		var covered: bool = covering.has(prop)
		prop.set_alpha(move_toward(prop.alpha, fade_opacity if covered else 1.0, step))
		if not covered and prop.alpha >= 1.0:
			_fading.erase(prop)


## Pushes a prop out of the way of plants, scenery, the travelers' starts and
## every spot a decoy or a pile can be rolled to, so the count (and every random draw) stays the same.
func _clear_of_keep_out(spot: Vector2) -> Vector2:
	for pass_index in NUDGE_PASSES:
		for point in slot_keep_out:  # (the plants' clearance is applied last, so it always holds)
			var away := spot - point
			if away.length() < SLOT_KEEP_OUT:
				spot = point + (away.normalized() if away.length() > 0.001 else Vector2.RIGHT) * SLOT_KEEP_OUT
		for point in keep_out:
			var away := spot - point
			if away.length() < KEEP_OUT:
				spot = point + (away.normalized() if away.length() > 0.001 else Vector2.RIGHT) * KEEP_OUT
	return spot


## Stones and trees scattered over the whole ground at the data's density.
## Placeholder dressing: no collision. Every third slot (and a tree slot in the alpine
## zone) is empty: it held a box rock. Its random draws are still made, so every stone
## and tree stays where it was.
func _build_props(props: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(props["seed"])
	var count := roundi(float(props["density_per_100m2"]) * ground_rect.get_area() / 100.0)
	var area := ground_rect.grow(-1.0)
	for i in count:
		var spot := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		spot = _clear_of_keep_out(spot)
		var turn := rng.randf_range(0.0, TAU)
		# The alpine grassland has no forest: its trees are the 구상나무 scenery.
		var kind := i % 3
		if kind == 2 and zone_at(spot.x)["id"] == "alpine":
			kind = 0
		if kind == 0:
			for draw in 3:  # the box's width, height and depth
				rng.randf()
			continue
		var prop := Prop.new()
		prop.position = Vector3(spot.x, terrain.height_at(spot.x), spot.y)
		prop.rotation.y = turn
		match kind:
			1:
				var cyl := CylinderMesh.new()
				cyl.top_radius = rng.randf_range(0.3, 0.5)
				cyl.bottom_radius = cyl.top_radius + 0.2
				cyl.height = rng.randf_range(0.5, 1.0)
				var rock := Traveler.gray_mesh(cyl, Color(0.45, 0.44, 0.43))
				rock.position.y = cyl.height / 2.0
				prop.add_child(rock)
			2:
				var trunk_mesh := CylinderMesh.new()
				trunk_mesh.top_radius = 0.22
				trunk_mesh.bottom_radius = 0.28
				trunk_mesh.height = 2.2
				var trunk := Traveler.gray_mesh(trunk_mesh, Color(0.34, 0.27, 0.2))
				trunk.position.y = 1.1
				prop.add_child(trunk)
				var crown_mesh := CylinderMesh.new()
				crown_mesh.top_radius = 0.0
				crown_mesh.bottom_radius = 1.2
				crown_mesh.height = 2.6
				var crown := Traveler.gray_mesh(crown_mesh, Color(0.2, 0.33, 0.24))
				crown.position.y = 3.2
				prop.add_child(crown)
		$Props.add_child(prop)
		_register_prop(prop)


## Asks Stuck whether the scene can still be finished and feeds the verdict to the
## countdown. Called after a pick and after the spelling view has closed (when
## the spares and the damage have settled); waits while the view is open or
## spare events are unsettled. Logs the verdict and its reason. Returns the verdict.
func evaluate_stuck(event: String) -> Dictionary:
	if exit_open:  # every word is done: there is nothing left to be stuck on, and no countdown can start
		stuck_verdict = {"stuck": false, "reason": "every word is done, the exit is open", "plan": []}
		_log_stuck(event, stuck_verdict, "")
		if countdown.verdict(false, picks_allowed()) == "cancelled":
			_stop_music_unless_counting()
		_refresh_stuck_hud()
		return stuck_verdict
	if spelling_hud.is_open() or spares.has_pending():
		_log_stuck(event, stuck_verdict, "deferred, the view is open or spares are unsettled")
		return stuck_verdict
	var solved := {}
	for id in spares.word_ids():
		solved[id] = spelling.solved(id).size()
	stuck_verdict = Stuck.analyze(spares, solved, _available_letters())
	_log_stuck(event, stuck_verdict, "")
	match countdown.verdict(stuck_verdict["stuck"], picks_allowed()):
		"started":
			_start_music()
		"cancelled":
			_stop_music_unless_counting()
	_refresh_stuck_hud()
	return stuck_verdict


func _log_stuck(event: String, verdict: Dictionary, note: String) -> void:
	var reason: String = (note + ": " if note != "" else "") + String(verdict["reason"])
	stuck_log.append({"event": event, "stuck": verdict["stuck"], "reason": reason})
	if DisplayServer.get_name() != "headless":
		print("stuck check (%s): %s, %s" % [event, "STUCK" if verdict["stuck"] else "not stuck", reason])


## One tick of the countdown and the kill. The clock stands still while the
## spelling view is open. In its last lockout seconds `restarting` is set (the
## one place besides begin_death_beat), so picks, walks, hover names and the
## spelling view are rejected through the checks that flag already has.
func _tick_stuck(delta: float) -> void:
	var holding: bool = spelling_hud.is_open() or pause_menu.is_open or backpack.is_open or is_gore_playing()
	countdown.paused = holding
	downed_countdown.clock.paused = holding
	_update_downed_clock()
	var stuck_fired: bool = countdown.tick(delta)
	var downed_fired: bool = downed_countdown.clock.tick(delta) and not GameState.all_downed()  # (both down: the scene is over already)
	if stuck_fired or downed_fired:
		_begin_monster(not stuck_fired)  # the kill's clock starts at the next tick, not with what is left of this one
	else:
		if (countdown.is_locked() or downed_countdown.clock.is_locked()) and not restarting:
			restarting = true
			picking.cancel_walk()
		_tick_monster(delta)
	_refresh_stuck_hud()


## Feeds the hearts to the downed countdown: it starts when one traveler is down, a revive
## cancels it (not in its last seconds), and the music follows.
func _update_downed_clock() -> void:
	match downed_countdown.update(not restarting and _dim == null and kill == null):
		"started":
			_start_music()
		"cancelled":
			_stop_music_unless_counting()


## The `pause` action (Esc, Options) with the spelling view closed: opens the pause menu and pauses the map, the
## countdown and the music. False (and nothing happens) while the view is open, the
## scene is restarting (the last second, the kill, the death beat), a traveler is
## dead or the menu is open already.
func open_pause_menu() -> bool:
	if spelling_hud.is_open() or discovery_hud.word_select.is_open() or (not picks_allowed() and exit_state != "hold") or _dim != null or kill != null:  # (Esc opens it over the black of the hold)
		return false
	if not pause_menu.open(true):
		return false
	picking.cancel_walk()
	_tip_plant = null  # a hover name would stay frozen on screen
	_tooltip.visible = false
	countdown.paused = true
	_silence_music(true)
	pause_hud.refresh()
	get_tree().paused = true
	return true


## A backpack key with the panel closed (the HUD calls this): opens Fernanda's
## backpack and pauses the map, the countdown and the music, as the pause menu
## does. False (and nothing happens) while the spelling view or the pause menu is
## open, the scene is restarting (the last second, the kill, the death beat, a
## restart asked for), a traveler is dead or the backpack is open already.
func open_backpack() -> bool:
	if not _panel_allowed() or not backpack.open(true):
		return false
	_pause_for_panel()
	return true


## A notebook quick key (`action` is "notebook_p1" or "notebook_p2"): opens the
## backpack panel on the 수첩 and pauses the map, the countdown and the music, under
## exactly the rules of open_backpack(): never over the spelling view or the pause
## menu, never while restarting, in a gore beat, a monster sequence or the death
## beat, or with a traveler dead. False (and nothing happens) otherwise.
func open_notebook(action: String) -> bool:
	if not _panel_allowed() or not backpack.open_notebook_quick(true, action, GameState.inventory.items()):
		return false
	_pause_for_panel()
	return true


## True if the backpack panel (or the notebook) may open now, apart from being open already.
func _panel_allowed() -> bool:
	return not (spelling_hud.is_open() or discovery_hud.word_select.is_open() or not picks_allowed() or _dim != null or kill != null or pause_menu.restart_requests > 0)


## The panel has just opened: the map, the countdown and the music stand still.
func _pause_for_panel() -> void:
	picking.cancel_walk()
	_tip_plant = null  # a hover name would stay frozen on screen
	_tooltip.visible = false
	countdown.paused = true
	_silence_music(true)
	backpack_hud.refresh()
	get_tree().paused = true


## Closes the backpack and lets the map, the countdown and the music go on in
## place. False if it was not open.
func close_backpack() -> bool:
	if not backpack.close():
		return false
	get_tree().paused = false
	countdown.paused = spelling_hud.is_open()
	_silence_music(false)
	backpack_hud.refresh()
	return true


## The menu said what was chosen ("ask" and "back" only change what it shows).
func _on_pause_chosen(result: String) -> void:
	if result == "resume" or result == "restart":
		get_tree().paused = false
		countdown.paused = spelling_hud.is_open()
		_silence_music(false)
	if result == "restart":
		_restart()  # the death path's own restart, without the beat
	elif result == "main_menu":
		GameState.exit_to_main_menu()
	elif result == "desktop":
		GameState.quit_to_desktop()


## Holds the countdown music still (its position and fade stay where they were)
## or lets it go on.
func _silence_music(silent: bool) -> void:
	_music.silence(silent)


## The countdown reached 0: stop the music, bring in the deer and start the kill.
## `for_downed` is the downed countdown's zero: the deer comes for the standing traveler first
## and leaves the one already lying alone (if both stand, a revive came too late: as the stuck one).
func _begin_monster(for_downed: bool = false) -> void:
	if kill != null:
		return
	Music.death_fade()
	restarting = true
	picking.cancel_walk()
	var standing := DownedCountdown.standing() if for_downed else ""
	countdown.abandon()  # one monster, whichever clock ran out first
	downed_countdown.clock.abandon()
	_stop_music()
	kill = KillTimeline.new(monster)
	kill.start()
	if standing != "":
		kill_order.append(standing)
		_monster_spare = GameState.partner_of(standing)
		kill_order.append(_monster_spare)
	else:
		for id in GameState.TRAVELERS:
			kill_order.append(id)
		kill_order.sort_custom(func(a: String, b: String) -> bool: return travelers[a].global_position.x < travelers[b].global_position.x)
	var first := _deer_landing(kill_order[0])
	_deer_start = Vector3(camera.global_position.x - camera_half_width() - float(monster["enter_margin"]), 0.0, first.z)
	_deer_start.y = terrain.height_at(_deer_start.x)
	deer = Deer.new()
	deer.setup(monster)
	add_child(deer)
	_place_deer()


## The deer's spot beside a traveler: `standoff` metres toward the side it came from.
func _deer_landing(id: String) -> Vector3:
	var spot: Vector3 = travelers[id].global_position + Vector3(-float(monster["standoff"]), 0.0, 0.0)
	spot.y = terrain.height_at(spot.x)
	return spot


## Puts the deer where the kill timeline says: a leap from just off the left edge
## of the screen onto the first traveler, then a hop to the second.
func _place_deer() -> void:
	var first := _deer_landing(kill_order[0])
	var arc := float(monster["arc_height"])
	var from := _deer_start
	var to := first
	var progress: float = kill.leap_progress()
	var lift := 4.0 * progress * (1.0 - progress) * arc
	if kill.time >= kill.hit_time(0):
		from = first
		to = _deer_landing(kill_order[1])
		progress = kill.gap_progress()
		lift = 4.0 * progress * (1.0 - progress) * arc * 0.5
	deer.global_position = from.lerp(to, progress) + Vector3(0.0, lift, 0.0)
	var heading := to - from
	deer.rotation.y = atan2(-heading.x, -heading.z)


func _tick_monster(delta: float) -> void:
	if kill == null:
		return
	for event in kill.tick(delta):
		match event:
			"hit_0":
				_monster_hit(0)
			"hit_1":
				_monster_hit(1)
			"done":
				begin_death_beat()
	_place_deer()


## The deer hits one traveler: a big blood burst, a red flash, the traveler thrown
## away and tipped over, and every heart gone (the first hit already kills both,
## by the both-die rule; the second traveler is brought down with it, in order).
func _monster_hit(index: int) -> void:
	var id := kill_order[index]
	if id == _monster_spare:  # already lying down: the deer came for the one standing
		return
	var traveler: Node3D = travelers[id]
	var away: Vector3 = traveler.global_position - deer.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.001 else Vector3.RIGHT
	_hit(id, float(monster["burst_strength"]), float(monster["tint_seconds"]))
	var toss: Vector3 = away * float(monster["knock_distance"])
	# It lands on the ground where it stops, lying on its side (a body's radius up).
	toss.y = terrain.height_at(traveler.global_position.x + toss.x) + Traveler.RADIUS - traveler.global_position.y
	traveler.knock_down(toss, float(monster["knock_seconds"]), float(monster["knock_tilt_degrees"]))
	GameState.damage_units(id, GameState.max_units(), "monster")


## The scene is dying or restarting: no countdown, no vignette, no music.
func _abandon_stuck() -> void:
	countdown.abandon()
	downed_countdown.clock.abandon()
	_stop_music()
	_refresh_stuck_hud()


## Starts the placeholder countdown music (the shared CountdownMusic; one tune whichever
## countdown runs).
func _start_music() -> void:
	_music.start()


func _stop_music() -> void:
	_music.stop()


## The music plays while either countdown runs.
func _stop_music_unless_counting() -> void:
	if not countdown.running and not downed_countdown.clock.running:
		_stop_music()


## The HUD shows the stuck or the downed clock, whichever has less time left.
func _refresh_stuck_hud(view_open: bool = false) -> void:
	stuck_hud.refresh(Countdown.soonest(countdown, downed_countdown.clock), view_open or spelling_hud.is_open())


# ---- The ending (data: foraging.ending): the exit note, the 고사목 and the black ----

## Builds the rules, the 고사목 and its keep-out for the props (they would otherwise stand in
## the gap). The 고사목 is scenery until the sixth word is done.
func _build_ending(data: Dictionary) -> void:
	ending = data
	ending_logic = Ending.new(data)
	ending_rng.seed = DecoyPlacement.derive_seed(placement_seed, 2)
	dead_tree = DeadTree.new()
	dead_tree.setup(data["dead_tree"])
	var at: Vector2 = ending_logic.tree_position()
	dead_tree.position = Vector3(at.x, terrain.height_at(at.x), at.y)
	$Scenery.add_child(dead_tree)
	_register_prop(dead_tree)
	var step := float(data["exit"]["keep_out_step"])
	var x: float = at.x - 2.0 * step
	while x <= float(data["exit"]["walk_to_x"]) + step:
		keep_out.append(Vector2(x, at.y))
		x += step
	for side in [-1.0, 1.0]:
		keep_out.append(Vector2(at.x, at.y + side * (ending_logic.gap_width() / 2.0 + 1.0)))


## The sixth word is done: the gap opens and the exit note's pause starts. The leftover
## decoys and piles stay live, and the stuck countdown can no longer start. Only once.
func _open_exit() -> void:
	if exit_open:
		return
	exit_open = true
	dead_tree.open(float(ending["dead_tree"]["open_s"]))
	for traveler in travelers.values():
		traveler.gap = ending_logic.gap_rect()
	countdown.abandon()
	_stop_music_unless_counting()  # (a downed countdown, if one runs, goes on)
	ending_logic.begin_wait()
	exit_opened.emit()


## True while the ending's clocks stand still: any panel or view is open, a gore beat
## plays, or the scene is dying.
func _ending_frozen() -> bool:
	return spelling_hud.is_open() or pause_menu.is_open or backpack.is_open or is_gore_playing() or _dim != null or restarting


## One tick of the ending: the fade once the exit is entered, else the exit trigger and
## the note's pause and flight.
func _tick_ending(delta: float) -> void:
	if exit_state == "fading":
		var done: bool = ending_logic.tick_fade(delta)
		ending_hud.set_alpha(1.0 if done else ending_logic.fade_alpha())
		if done:
			_exit_faded()
		return
	if not exit_open or exit_state != "" or _ending_frozen():
		return
	var spot := Vector2(player.global_position.x, player.global_position.z)
	if ending_logic.trigger_rect().has_point(spot):
		if not revive.block_leave():  # nobody downed: leave. Else the note shows and nothing else happens
			_begin_exit()
			return
	match ending_logic.phase:
		Ending.WAITING:
			if ending_logic.tick_wait(delta):
				_launch_note()
		Ending.FLYING:
			_fly_note(delta, spot)


## The human traveler is in the trigger: input stops, the screen starts to go black, and
## what they carry is kept for the next scene.
func _begin_exit() -> void:
	exit_state = "fading"
	picking.cancel_walk()
	_tip_plant = null
	_tooltip.visible = false
	ending_logic.begin_fade()
	GameState.store_pending_bank(ending_logic.next_id())
	exit_started.emit()


## The screen is black: hand over to the next scene, or hold if it is not built.
func _exit_faded() -> void:
	ending_hud.set_alpha(1.0)
	var target: String = ending_logic.next_id()
	var path: String = ending_logic.scene_path(target)
	if path == "":
		exit_state = "hold"
		ending_hud.show_line(ending_logic.hold_text(target))
		return
	exit_state = "handed_off"
	exit_handoff.emit(target, path)
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(path)


## True if the exit note may lie at (x, z): inside the walk limits and clear of the edges,
## the 고사목, every plant and pile, and every prop (data: ending.note.clear_*, or the
## smaller ending.note.relaxed.clear_* when `relaxed`).
func _note_spot_ok(spot: Vector2, relaxed: bool = false) -> bool:
	var paper: Dictionary = ending["note"]["relaxed"] if relaxed else ending["note"]
	var edge := float(paper["clear_edge"])
	if not walk_bounds().grow(-edge).has_point(spot) or spot.y > near_limit_at(spot.x) - edge:
		return false
	if spot.distance_to(ending_logic.tree_position()) < float(paper["clear_tree"]):
		return false
	var apart := float(paper["clear_plant"])
	for plant in plants:
		if Vector2(plant.global_position.x, plant.global_position.z).distance_to(spot) < apart:
			return false
	for pile in piles:
		if pile != null and Vector2(pile.global_position.x, pile.global_position.z).distance_to(spot) < apart:
			return false
	var around := float(paper["clear_prop"])
	for neighbour in range(floori(spot.x / FADE_CELL) - 1, floori(spot.x / FADE_CELL) + 2):
		for prop in _props_by_cell.get(neighbour, []):
			var box: AABB = prop.bounds
			if Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(around).has_point(spot):
				return false
	return true


func _ground_at(spot: Vector2) -> Vector3:
	return Vector3(spot.x, terrain.height_at(spot.x), spot.y)


## The pause is over: picks the landing spot near the human traveler and sends the note
## in from off the right (uphill) edge of the view.
func _launch_note() -> void:
	var paper: Dictionary = ending["note"]
	var origin := Vector2(player.global_position.x, player.global_position.z)
	var chosen: Dictionary = _choose_note_spot(origin)
	if note_spot_source == "none valid":
		push_warning("No clear ground for the exit note within reach of the traveler; it lands in the open")
	var spot: Vector2 = chosen["spot"]
	var start := _ground_at(spot)
	start.x = maxf(camera.global_position.x + camera_half_width() + float(paper["start_margin"]), spot.x + float(paper["start_margin"]))
	start.y += float(paper["start_height"])
	note_node = ExitNote.new()
	note_node.setup(paper)
	add_child(note_node)
	ending_logic.begin_flight(start, _ground_at(spot), spot, ending_rng.randf_range(0.0, TAU))
	_pose_note()


## A landing spot 1.5-3 m from `origin` (see Ending.choose_spot). If the ring has no clear
## ground at all, the clearances relax (source "relaxed"). `note_spot_source` says how it went.
func _choose_note_spot(origin: Vector2) -> Dictionary:
	var chosen: Dictionary = ending_logic.choose_spot(ending_rng, origin, _note_spot_ok)
	if chosen["source"] == "none valid":
		var relaxed: Dictionary = ending_logic.choose_spot(ending_rng, origin, _note_spot_ok.bind(true))
		if relaxed["source"] != "none valid":
			relaxed["source"] = "relaxed"
		chosen = relaxed
	note_spot_source = String(chosen["source"])
	return chosen


func _pose_note() -> void:
	var pose: Dictionary = ending_logic.pose()
	note_node.global_position = pose["position"]
	note_node.rotation = pose["rotation"]


## One tick of the flight. If the human traveler has walked out of the 1.5-3 m range the
## note is re-aimed from where it is; it lands when its line has been flown and the
## traveler is in range.
func _fly_note(delta: float, from: Vector2) -> void:
	if not ending_logic.in_range(from, ending_logic.spot):
		_retarget_note(from)
	var ended: bool = ending_logic.tick_flight(delta)
	_pose_note()
	if not ended:
		return
	if not ending_logic.in_range(from, ending_logic.spot):
		_retarget_note(from)
		return
	_land_note()


func _retarget_note(from: Vector2) -> void:
	var chosen: Dictionary = _choose_note_spot(from)
	ending_logic.retarget(_ground_at(chosen["spot"]), chosen["spot"])


## The note comes to rest flat on the ground and can be picked (nearest-target logic and
## reach ring, like a chaos pile: no name, no glow).
func _land_note() -> void:
	ending_logic.land()
	var spot: Vector2 = ending_logic.spot
	var at := _ground_at(spot)
	at.y += float(ending["note"]["rest_lift"])
	note_node.global_position = at
	note_node.rotation = Vector3(-PI / 2.0, ending_logic.rest_yaw, 0.0)
	picking.add_note(spot)
	note_landed.emit()


## Takes the landed note: 수민's note goes into the backpack and "+1 note" floats up from
## it. Does nothing if it has not landed, is gone already or picks are not allowed. Only
## the human traveler's position is ever asked (pick_nearest), never the partner's.
func pick_note() -> void:
	var result: Dictionary = picking.pick_note(picks_allowed())
	if result["result"] == "none":
		return
	var at: Vector3 = note_node.global_position
	ending_logic.take()
	note_node.get_parent().remove_child(note_node)
	note_node.queue_free()
	note_node = null
	if GameState.inventory.add(String(ending["note"]["item"])):
		_float_label(String(ending["note"]["pickup_text"]), at + Vector3(0.0, 0.5, 0.0))
	note_picked.emit()


## A death or Restart scene: the note (flying or lying) is gone, the gap is shut, the black
## is lifted and the bank waiting for the next scene is thrown away. (The scene is then
## reloaded; a map that is not the current scene, as in the tests, is just reset here.)
func _clear_ending() -> void:
	if note_node != null and is_instance_valid(note_node):
		note_node.get_parent().remove_child(note_node)
		note_node.queue_free()
	note_node = null
	picking.clear_note()
	ending_logic = Ending.new(ending)
	exit_open = false
	exit_state = ""
	dead_tree.close()
	for traveler in travelers.values():
		traveler.gap = Rect2()
	ending_hud.set_alpha(0.0)
	ending_hud.hide_line()
	GameState.discard_pending_bank()
