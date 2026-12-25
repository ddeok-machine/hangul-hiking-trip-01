extends Node3D
## The camp, walking phase only (K2a; the camp cooking scene roadmap §1-§4). A small flat
## top-down map in fixed dusk light with placeholder trees and rocks and an unlit ring of stones (the
## fire spot). The travelers arrive with what the eruption banked (hearts, backpack, tools, lost
## parts, the dead: GameState.begin_scene applies it). Wounds show on the mannequin (the disaster
## scene's body_view) with some bleeding; a dead traveler lies on the ground beside the ring and can do
## nothing. The pot lies under a rock at one of the data's spots; it is lifted, carried in the
## hands and placed on the fire spot (pot.gd).
##
## No fuel, fire, notes, cooking, sky clock, helicopter or NPCs yet. No predators, letters, downed
## countdown or timers: nobody can die here, and one dead traveler never ends anything.
## Everything the scene shows comes from the mountain's camp.walk block; the walking, the HUDs, the
## backpack, the ground items, the revive and the pause menu are the other scenes' own code, called.
##
## Two players (K2a-ii): in co-op (GameState.two_player, or --coop) P2 walks the second traveler with the
## p2_* actions (arrows, Enter, pad 1) and P1 the first with the p1_* ones (WASD, Space, pad 0); there is
## no AI follower. Both act on their own and at the same time (walk, lift the rock, carry, put down and
## place the pot, pick up, revive). A dead traveler's player can do nothing; the living one's player
## carries on with their own keys. One camera (scripts/group_camera.gd) keeps every living traveler in
## view. Solo is one player and an AI partner, as before.
##
## Launch arguments (after --): --coop, --seed=N (the pot's spot), --debug-kit (as in the animal
## scene), --debug-wounded (P1 without the left arm and hand, P2 without a cheek, 2 hearts each),
## --debug-dead (P2 dead by "neck", co-op). The dev aids only apply to a scene launched directly
## (no pending bank).

const Traveler := preload("res://scenes/foraging/traveler.gd")
const HeartsHud := preload("res://scenes/foraging/hearts_hud.gd")
const PauseMenu := preload("res://scenes/foraging/pause_menu.gd")
const PauseMenuHud := preload("res://scenes/foraging/pause_menu_hud.gd")
const Backpack := preload("res://scenes/foraging/backpack.gd")
const BackpackHud := preload("res://scenes/foraging/backpack_hud.gd")
const GroundItems := preload("res://scenes/foraging/ground_items.gd")
const Revive := preload("res://scenes/foraging/revive.gd")
const ReviveView := preload("res://scenes/foraging/revive_view.gd")
const FloatLabel := preload("res://scenes/foraging/float_label.gd")
const BodyView := preload("res://scenes/disaster/body_view.gd")
const BodyState := preload("res://scenes/disaster/body_state.gd")
const Crossing := preload("res://scenes/animals/crossing.gd")
const GroupCamera := preload("res://scripts/group_camera.gd")
const Pot := preload("res://scenes/camp/pot.gd")
const CampData := preload("res://scenes/camp/camp_data.gd")
const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

const SEED_KEY := "camp"
const COOP_ARG := "--coop"
const KIT_ARG := "--debug-kit"
const WOUNDED_ARG := "--debug-wounded"
const DEAD_ARG := "--debug-dead"

## Set by tests (and nothing else) before a scene is built: >= 0 fixes the seed (a --seed=N argument
## does the same when this is -1).
static var seed_override := -1
## Set by tests: act as the launch arguments.
static var debug_kit_override := false
static var debug_wounded_override := false
static var debug_dead_override := false

@onready var camera: Camera3D = $Camera3D

var config: Dictionary = {}  ## camp.walk
var stage_width := 0.0
var stage_depth := 0.0
var ground_rect := Rect2()
var camp_seed := 0
var travelers: Dictionary = {}  ## id -> Traveler
var views: Dictionary = {}  ## id -> BodyView (the mannequin)
var corpse_middles: Dictionary = {}  ## id -> where a dead traveler's body lies (its middle, over x, z)
var bodies: Dictionary = {}  ## id -> BodyState (what the traveler lost)
var player: CharacterBody3D  ## solo: the controlled traveler. Co-op: P1's
var partner: CharacterBody3D  ## solo: the AI partner. Co-op: P2's
## The traveler of player 1 and of player 2 (co-op); fixed for the scene.
var p_ids: Array[String] = []
var group_camera  ## GroupCamera
var fire_at := Vector2.ZERO
var pot  ## Pot
var pot_node: Node3D
var rock_node: MeshInstance3D  ## the rock the pot lies under
var rock_nodes: Array[MeshInstance3D] = []  ## every rock of a pot spot (the lifted one included)
var trail_spots: Array[MeshInstance3D] = []  ## blood on the ground
var pools: Array[MeshInstance3D] = []  ## under a corpse
var drips: Dictionary = {}  ## id -> CPUParticles3D at the cut of a bleeding traveler
var pause_menu
var pause_hud: CanvasLayer
var backpack
var backpack_hud: CanvasLayer
var ground_items
var hearts_hud: CanvasLayer
var revive
var revive_view: Node3D
var revive_config: Dictionary = {}
var prompt_label: Label  ## player 1's (the only one in solo)
var prompt_labels: Dictionary = {}  ## player number -> Label
var line_label: Label
var line_left := 0.0
var restarting := false
## Who opened the backpack ("" = closed): what a dropped item leaves from.
var backpack_user := ""
var debug_kit := false

signal restarted
## The pot went onto the fire spot for good.
signal pot_placed

var _ui: Dictionary = {}
var _float_config: Dictionary = {}
var _body_cfg: Dictionary = {}
var _disaster: Dictionary = {}
var _trail_last: Dictionary = {}
var _trail_acc: Dictionary = {}
var _pad_of := {1: false, 2: false}  ## player number -> true while their last input was a gamepad's
var _slumped: Dictionary = {}  ## id -> true while a downed (not dead) body lies


func _ready() -> void:
	var mountain := Content.mountain(GameState.game_id)
	config = CampData.of_mountain(GameState.game_id).get("walk", {})
	if config.is_empty():
		push_error("No camp.walk data for %s" % GameState.game_id)
		return
	_ui = mountain[String(config["ui_from"])]
	_disaster = mountain[String(config["body_from"])]
	_body_cfg = _disaster["scene"]["body"]
	_float_config = _ui["decoy_rewards"]["floating_label"]
	Music.play_playlist(String(config["music_playlist"]))  # an empty playlist: silence (no camp track yet)
	stage_width = float(config["stage"]["width"])
	stage_depth = float(config["stage"]["depth"])
	var apron: Dictionary = config["apron"]
	var side := float(apron["sides"])
	var far := float(apron["far"])
	ground_rect = Rect2(Vector2(-side, -stage_depth / 2.0 - far), Vector2(stage_width + 2.0 * side, stage_depth + far + side))
	fire_at = Vector2(float(config["fire_spot"]["at"][0]), float(config["fire_spot"]["at"][1]))
	group_camera = GroupCamera.new(camera, config["camera"], Rect2(Vector2(0.0, -stage_depth / 2.0), Vector2(stage_width, stage_depth)))
	_build_light()
	if OS.get_cmdline_user_args().has(COOP_ARG) or OS.get_cmdline_args().has(COOP_ARG):
		GameState.two_player = true
	debug_kit = debug_kit_on()
	_apply_debug_states()  # before the scene-start snapshot, so a restart keeps them
	_give_debug_kit()
	GameState.begin_scene(String(config["begin_id"]))  # a pending bank for this scene is applied here
	_choose_seed()
	pot = Pot.new(config["pot"], config["fire_spot"], camp_seed)
	_build_ground()
	_build_travelers()
	_build_scenery()
	_build_fire_spot()
	_build_pot()
	hearts_hud = HeartsHud.new()
	add_child(hearts_hud)
	hearts_hud.setup(_ui["hearts_hud"])
	pause_menu = PauseMenu.new()
	pause_hud = PauseMenuHud.new()
	add_child(pause_hud)
	pause_hud.setup(pause_menu, _ui["pause_menu"])
	pause_hud.chosen.connect(_on_pause_chosen)
	backpack = Backpack.new()
	backpack_hud = BackpackHud.new()
	add_child(backpack_hud)
	backpack_hud.setup(backpack, GameState.inventory, _ui["backpack_hud"])
	backpack_hud.set_tools(GameState.tools)
	backpack_hud.open_handler = func() -> bool: return open_backpack()
	backpack_hud.notebook_open_handler = open_notebook
	backpack_hud.close_requested.connect(close_backpack)
	ground_items = GroundItems.new()
	ground_items.setup(_ui["ground_items"], func(_x: float) -> float: return 0.0)
	add_child(ground_items)
	backpack_hud.drop_handler = drop_item
	revive_config = (Content.rules["revive"] as Dictionary).duplicate()
	revive_config["bleed_out_s"] = 0.0  # nobody bleeds out here
	revive = Revive.new(revive_config)
	revive_view = ReviveView.new()
	add_child(revive_view)
	revive_view.setup(revive_config)
	_build_texts()
	GameState.traveler_downed.connect(_on_traveler_downed)
	_sync_downed()
	update_camera(0.0, true)
	_refresh_texts()


func _exit_tree() -> void:
	if GameState.traveler_downed.is_connected(_on_traveler_downed):
		GameState.traveler_downed.disconnect(_on_traveler_downed)
	if (pause_menu != null and pause_menu.is_open) or (backpack != null and backpack.is_open):  # never leave the tree paused behind
		get_tree().paused = false


func _physics_process(delta: float) -> void:
	step(InputPrompts.walk_vector(1), delta, InputPrompts.walk_vector(2) if is_coop() else Vector2.ZERO)


func _input(event: InputEvent) -> void:
	_note_device(event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		open_pause_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("p1_pick"):  # no echo: holding the key acts once
		pick_nearest(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("p2_pick"):
		pick_nearest(2)
		get_viewport().set_input_as_handled()


## Which device each player used last, for the names their prompts show: a pad's own button or stick
## is that pad's player (pad 0 is P1, pad 1 is P2); a key is the player whose keys it is.
func _note_device(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and (event.device == 0 or event.device == 1):
		_pad_of[event.device + 1] = true
	elif event is InputEventJoypadMotion and (event.device == 0 or event.device == 1) and absf(event.axis_value) >= InputPrompts.stick_threshold():
		_pad_of[event.device + 1] = true
	elif event is InputEventKey and event.pressed:
		for num in [1, 2]:
			for action in ["p%d_left", "p%d_right", "p%d_up", "p%d_down", "p%d_pick", "backpack_p%d", "notebook_p%d"]:
				if event.is_action(action % num):
					_pad_of[num] = false


## True when two players play (each with their own traveler and keys).
func is_coop() -> bool:
	return GameState.two_player


## The traveler `num` (1 or 2) plays now: solo, the controlled one whichever the number; co-op, that
## player's own, 0 meaning the first of the two who can act. "" if there is none.
func actor_of(num := 0) -> String:
	if not is_coop():
		return GameState.controlled
	if num == 0:
		for id in p_ids:
			if can_act(id):
				return id
		return p_ids[0]
	return p_ids[num - 1]


## True if `id` stands and may act: not downed, not dead.
func can_act(id: String) -> bool:
	return id != "" and travelers.has(id) and not GameState.is_downed(id)


## The player number of traveler `id` in co-op (0 in solo or for nobody).
func player_of(id: String) -> int:
	return p_ids.find(id) + 1 if is_coop() and p_ids.has(id) else 0


## One tick of the map. Public so tests can drive it without a keyboard. While the pause menu or
## the backpack is open nobody walks. A downed or dead traveler never does.
func step(input: Vector2, delta: float, input2 := Vector2.ZERO) -> void:
	_sync_downed()  # first: control goes to a standing traveler before anybody is driven
	var menus_closed: bool = not pause_menu.is_open and not backpack.is_open
	if not restarting and menus_closed:
		if is_coop():  # two players: each drives their own traveler, if it stands (a dead one's player does nothing)
			if can_act(p_ids[0]):
				travelers[p_ids[0]].drive(input, delta)
			if can_act(p_ids[1]):
				travelers[p_ids[1]].drive(input2, delta)
		else:
			if not GameState.is_downed(GameState.controlled):
				player.drive(input, delta)
			if not GameState.is_downed(GameState.partner_of(GameState.controlled)):
				partner.follow(player.global_position, float(config["partner_stop_distance"]), delta)
		_tick_revive(delta)
		for id in views:
			views[id].advance(delta)
		line_left = maxf(line_left - delta, 0.0)
	_sync_downed()
	_tick_trail()
	_keep_in_view()  # (against the view as it was: one who walks on into the edge is held there, the other is not dragged)
	update_camera(delta)
	_sync_pot()
	revive_view.refresh(revive, _viewer(), _world_positions(), func(_x: float) -> float: return 0.0)
	_refresh_texts()


# ---- Dev aids ----

func debug_kit_on() -> bool:
	return debug_kit_override or OS.get_cmdline_user_args().has(KIT_ARG) or OS.get_cmdline_args().has(KIT_ARG)


func debug_wounded_on() -> bool:
	return debug_wounded_override or OS.get_cmdline_user_args().has(WOUNDED_ARG) or OS.get_cmdline_args().has(WOUNDED_ARG)


func debug_dead_on() -> bool:
	return debug_dead_override or OS.get_cmdline_user_args().has(DEAD_ARG) or OS.get_cmdline_args().has(DEAD_ARG)


## --debug-wounded and --debug-dead: the carried state a real arrival would bring. P1 is the controlled
## traveler, P2 their partner. Not when a bank is waiting (a real arrival).
func _apply_debug_states() -> void:
	if GameState.has_pending_bank():
		return
	var debug: Dictionary = config["debug"]
	var p1 := GameState.controlled
	var p2 := GameState.partner_of(p1)
	if debug_wounded_on():
		var wounded: Dictionary = debug["wounded"]
		GameState.set_carried(p1, wounded["p1_lost"], "")
		GameState.set_carried(p2, wounded["p2_lost"], "")
		for id in [p1, p2]:
			GameState.heart_units[id] = int(wounded["hearts"]) * GameState.units_per_heart()
			GameState.hearts_changed.emit(id, GameState.heart_units[id])
	if debug_dead_on():
		GameState.two_player = true
		GameState.set_carried(p2, GameState.carried_of(p2)["lost"], String(debug["dead"]["cause"]))


## The kit (the debug_kit of the block named by debug_kit_from) goes into the backpack and onto the
## belt, once per hike.
func _give_debug_kit() -> void:
	var kit_from: Dictionary = Content.mountain(GameState.game_id).get(String(config["debug_kit_from"]), {})
	if not debug_kit or not kit_from.has("debug_kit") or GameState.kits_given.has("camp_debug_kit"):
		return
	GameState.kits_given["camp_debug_kit"] = true
	for entry in kit_from["debug_kit"]["items"]:
		GameState.inventory.add(String(entry["item"]), int(entry["count"]))
	for tool_id in kit_from["debug_kit"]["tools"]:
		GameState.tools.add(String(tool_id))


## The seed of this scene start: `seed_override` (tests), else --seed=N, else the one this hike
## already rolled (so Restart scene keeps the pot under its rock), else a new random one.
func _choose_seed() -> void:
	var found := false
	if seed_override >= 0:
		camp_seed = seed_override
		found = true
	else:
		var arg := Crossing.seed_from_args(OS.get_cmdline_user_args())
		if arg["problem"] != "":
			push_error("%s: --seed ignored" % arg["problem"])
		if arg["found"]:
			camp_seed = arg["seed"]
			found = true
		elif GameState.scene_seeds.has(SEED_KEY):
			camp_seed = int(GameState.scene_seeds[SEED_KEY])
			found = true
	if not found:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		camp_seed = rng.seed
	GameState.scene_seeds[SEED_KEY] = camp_seed
	print("camp_seed=%d" % camp_seed)


# ---- The pot ----

## The interact key of player `num` (1 or 2; solo: the one player; 0: the first who can act). What it
## does, in order: while that traveler holds the pot only the pot (place it at the fire spot, else put
## it down); else a downed traveler in range (revive), the pot (lift the rock, pick it up), a dropped
## item. The other player is free to do any of it at the same time. True if something was done.
func pick_nearest(num := 0) -> bool:
	if not picks_allowed(num):
		return false
	var id := actor_of(num)
	if _carries(id):
		return _pot_interact(id)
	if press_revive(num) != "none":
		return true
	if _pot_interact(id):
		return true
	var dropped: int = ground_items.nearest(_flat_of(travelers[id]), float(_ui["picking"]["pick_radius"]))
	if dropped >= 0:
		return not pick_ground(dropped, num).is_empty()
	return false


## True while `id` holds the pot in the hands.
func _carries(id: String) -> bool:
	return pot.is_carried() and pot.carrier == id


func _pot_interact(id: String) -> bool:
	var result: Dictionary = pot.interact(id, _flat_of(travelers[id]), _put_down_spot(id))
	if result.is_empty():
		return false
	_sync_pot()
	if result["action"] == Pot.PLACE:
		var line: Dictionary = config["pot"]["placed_line"]
		line_left = float(line["show_s"])
		_refresh_texts()
		pot_placed.emit()
	return true


## Where a pot put down by `id` lands: put_down_m in front of them, on the walkable ground.
func _put_down_spot(id: String) -> Vector2:
	var holder: Node3D = travelers[id]
	var forward := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, holder.rotation.y)
	var spot := _flat_of(holder) + Vector2(forward.x, forward.z) * float(config["pot"]["put_down_m"])
	var box := walk_bounds()
	return Vector2(clampf(spot.x, box.position.x, box.end.x), clampf(spot.y, box.position.y, box.end.y))


## What the interact key would do with the pot for player `num` now ("" = nothing).
func pot_action(num := 0) -> String:
	if not picks_allowed(num):
		return ""
	var id := actor_of(num)
	return pot.action_for(id, _flat_of(travelers[id]))


## The prompt of player `num`: the pot action's text with that player's own key or button names (the
## gamepad's if their last input was one's, else the keyboard's).
func prompt_text(num := 0) -> String:
	var action := pot_action(num)
	if action == "":
		return ""
	var text := String(config["prompts"][action])
	if is_coop():
		text = text.replace("{p1_pick}", "{p%d_pick}" % maxi(num, 1))
		return InputPrompts.fill(text, InputPrompts.DEVICE_PAD if _pad_of[maxi(num, 1)] else InputPrompts.DEVICE_KEYBOARD)
	return InputPrompts.fill(text)


## The line after placing the pot ("" once its seconds are over).
func line_text() -> String:
	return String(config["pot"]["placed_line"]["text"]) if line_left > 0.0 else ""


## Puts the pot and its rock where the pot's phase says.
func _sync_pot() -> void:
	if pot_node == null:
		return
	var rock_cfg: Dictionary = config["pot"]["rock"]
	var ground := Vector3(pot.at.x, 0.0, pot.at.y)
	match pot.phase:
		Pot.HIDDEN, Pot.LIFTED, Pot.DOWN:
			pot_node.global_position = ground
			pot_node.rotation = Vector3.ZERO
		Pot.CARRIED:
			var holder: Node3D = travelers[pot.carrier]
			var forward := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, holder.rotation.y)
			var carry: Dictionary = config["pot"]["carry"]
			pot_node.global_position = holder.global_position + forward * float(carry["forward_m"]) + Vector3.UP * float(carry["lift_m"])
			pot_node.rotation = Vector3(0.0, holder.rotation.y, 0.0)
		Pot.PLACED:
			pot_node.global_position = Vector3(fire_at.x, float(config["fire_spot"]["stone_size"][1]) * 0.5, fire_at.y)
			pot_node.rotation = Vector3.ZERO
	var lifted: bool = pot.phase != Pot.HIDDEN
	var rock_at := Vector3(pot.rock_spot().x, float(rock_cfg["size_m"][1]) / 2.0, pot.rock_spot().y)
	if lifted:
		var off: Array = rock_cfg["lift_offset_m"]
		rock_node.position = rock_at + Vector3(float(off[0]), float(rock_cfg["lift_raise_m"]), float(off[2]))
		rock_node.rotation = Vector3(0.0, 0.0, -deg_to_rad(float(rock_cfg["lift_tilt_deg"])))
	else:
		rock_node.position = rock_at
		rock_node.rotation = Vector3.ZERO


# ---- Downed, dead, revive ----

func _on_traveler_downed(_id: String, _injury: String) -> void:
	_sync_downed()


## Puts every body in the pose its hearts say, greys a dead traveler's hearts, hands control to the
## partner when the controlled traveler is down and the partner is not, and puts down a pot whose
## carrier went down.
func _sync_downed() -> void:
	for id in travelers:
		var view = views[id]
		if GameState.is_dead(id):
			continue  # a corpse was laid down when the scene was built, for good
		if GameState.is_downed(id) and not _slumped.has(id):
			_slumped[id] = true
			view.slump()
		elif not GameState.is_downed(id) and _slumped.has(id):
			_slumped.erase(id)
			view.unslump()
	if hearts_hud != null:
		var grey: Dictionary = config["corpse"]["hearts_greyed"]
		for id in GameState.TRAVELERS:
			hearts_hud.set_greyed(id, GameState.is_dead(id), _color(grey["outline_color"]), _color(grey["name_color"]))
	if not is_coop():  # solo: the one player is handed to the partner when their traveler is down
		var who := Revive.controller()
		if who != GameState.controlled:
			GameState.controlled = who
			player = travelers[who]
			partner = travelers[GameState.partner_of(who)]
	if pot != null and pot.is_carried() and GameState.is_downed(pot.carrier):
		pot.drop_at(_flat_of(travelers[pot.carrier]))


## The pick action with a downed (not dead) traveler in range: starts the revive channel, or shows
## the no-item note. "none" if nobody is in range (nothing was done).
func press_revive(num := 0) -> String:
	return revive.press(actor_of(num), _flat_positions())


func _tick_revive(delta: float) -> void:
	var rescuer: String = revive.rescuer if revive.is_channeling() else actor_of(0)
	for event in revive.tick(delta, rescuer, _flat_positions()):
		if String(event["event"]) == "revived":
			var id := String(event["id"])
			_slumped.erase(id)
			views[id].unslump()
			var item_name := String(Content.item(String(event["item"]))["name_ko"])
			FloatLabel.make(self, "-1 %s" % item_name, travelers[id].global_position + Vector3(0.0, float(config["float_lift_m"]), 0.0), _float_config)


func _flat_positions() -> Dictionary:
	var out := {}
	for id in travelers:
		out[id] = _flat_of(travelers[id])
	return out


func _world_positions() -> Dictionary:
	var out := {}
	for id in travelers:
		out[id] = travelers[id].global_position
	return out


func _flat_of(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


## True if player `num` may act now: their traveler stands, and no menu, panel or restart is up.
func picks_allowed(num := 0) -> bool:
	return not restarting and not pause_menu.is_open and not backpack.is_open and can_act(actor_of(num))


## The traveler whose revive ring is drawn: the one who stands (the first, if both do).
func _viewer() -> String:
	return actor_of(0)


# ---- Ground items and the backpack ----

## One item from the backpack lands by the controlled traveler's feet, on walkable ground. `uses` is
## a tool's uses left. False if the item is unknown.
func drop_item(item_id: String, uses := -1) -> bool:
	var dropper: String = backpack_user if backpack_user != "" else actor_of(0)
	var spot: Vector2 = ground_items.landing_spot(_flat_of(travelers[dropper]))
	var box := walk_bounds()
	spot = Vector2(clampf(spot.x, box.position.x, box.end.x), clampf(spot.y, box.position.y, box.end.y))
	return ground_items.drop(item_id, spot, uses) >= 0


## A dropped item goes back to the bag (a tool onto the belt with the uses it had), with a floating
## "+1 쌍화탕". {} if picks are not allowed now or the pot is in the hands (nothing else is picked up
## then); else {"item"}.
func pick_ground(index: int, num := 0) -> Dictionary:
	if not picks_allowed(num) or _carries(actor_of(num)) or index < 0 or index >= ground_items.count():
		return {}
	var at: Vector3 = ground_items.node_of(index).global_position
	var entry: Dictionary = ground_items.take(index)
	var item_id := String(entry["id"])
	if String(Content.item(item_id).get("kind", "")) == "tool":
		GameState.tools.add(item_id, int(entry["uses"]))
	else:
		GameState.inventory.add(item_id)
	FloatLabel.make(self, "+1 %s" % GroundItems.name_of(item_id), at + Vector3(0.0, float(config["float_lift_m"]) - 1.0, 0.0), _float_config)
	return {"item": item_id}


# ---- Menus (the animal scene's, with the same keys) ----

## The `pause` action (Esc, Options): opens the pause menu and pauses the map. False while the
## backpack is open or a restart was asked for.
func open_pause_menu() -> bool:
	if backpack.is_open or restarting or not pause_menu.open(true):
		return false
	pause_hud.refresh()
	get_tree().paused = true
	return true


## A backpack key with the panel closed (the HUD calls this). `num` is the player whose key it was
## (co-op; 0 reads which of the two keys is down, else the first who can act). False for a player
## whose traveler is downed or dead, while the pause menu is open or a restart was asked for.
func open_backpack(num := 0) -> bool:
	if num == 0:
		num = _key_player("backpack_p1", "backpack_p2")
	if not _panel_allowed(num) or not backpack.open(true):
		return false
	backpack_user = actor_of(num)
	_pause_for_panel()
	return true


func open_notebook(action: String) -> bool:
	var num := 2 if action.ends_with("p2") else 1
	if not _panel_allowed(num) or not backpack.open_notebook_quick(true, action, GameState.inventory.items()):
		return false
	backpack_user = actor_of(num)
	_pause_for_panel()
	return true


## Which player's key is down now (0: neither, or solo).
func _key_player(p1_action: String, p2_action: String) -> int:
	if not is_coop():
		return 0
	if Input.is_action_pressed(p2_action) and not Input.is_action_pressed(p1_action):
		return 2
	return 1 if Input.is_action_pressed(p1_action) else 0


func _panel_allowed(num := 0) -> bool:
	return can_act(actor_of(num)) and not pause_menu.is_open and pause_menu.restart_requests == 0 and not restarting


func _pause_for_panel() -> void:
	backpack_hud.refresh()
	get_tree().paused = true


func close_backpack() -> bool:
	if not backpack.close():
		return false
	backpack_user = ""
	get_tree().paused = false
	backpack_hud.refresh()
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


## Restart scene: hearts, wounds, the dead, the backpack and tools go back to what the scene began
## with and the scene is reloaded (the pot lies under the same rock: the seed is kept for the hike).
func _restart() -> void:
	GameState.restart_scene()
	ground_items.clear()
	backpack.reset()
	backpack_hud.refresh()
	restarted.emit()
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


# ---- Walking and the camera ----

## The box a traveler's feet may stand in over (x, z): the stage, less the body radius.
func walk_bounds() -> Rect2:
	var r := Traveler.RADIUS
	return Rect2(Vector2(r, -stage_depth / 2.0 + r), Vector2(stage_width - 2.0 * r, stage_depth - 2.0 * r))


## Where the ray through a screen point meets the (flat) ground, over (x, z).
func ground_hit(screen: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var hit := origin + direction * (-origin.y / direction.y)
	return Vector2(hit.x, hit.z)


## The one camera (scripts/group_camera.gd): it follows the middle of every living traveler (a dead
## one does not count) and pulls back as they part, up to the data's size_max.
func update_camera(delta: float, snap: bool = false) -> void:
	var points: Array = []
	for id in travelers:
		if not GameState.is_dead(id):
			points.append(_flat_of(travelers[id]))
	group_camera.update(points, delta, get_viewport().get_visible_rect().size, snap)


## At the camera's limit a traveler stops at the screen's edge: any standing traveler the view no
## longer holds is moved back inside it (edge_m from the edge). Only while the view cannot
## pull back any more (they are farther apart than size_max holds).
func _keep_in_view() -> void:
	if not group_camera.limited:  # (while the view can still pull back it keeps up with them)
		return
	for id in travelers:
		if GameState.is_dead(id):
			continue
		var at := _flat_of(travelers[id])
		var held: Vector2 = group_camera.clamp_into_view(at)
		if held != at:
			travelers[id].global_position = Vector3(held.x, travelers[id].global_position.y, held.y)


# ---- Building ----

func _build_light() -> void:
	var light: Dictionary = config["light"]
	var env: Environment = $WorldEnvironment.environment
	env.background_color = _color(light["backdrop_color"])
	env.ambient_light_color = _color(light["ambient_color"])
	env.ambient_light_energy = float(light["ambient_energy"])
	var sun: DirectionalLight3D = $Sun
	sun.light_color = _color(light["sun_color"])
	sun.light_energy = float(light["sun_energy"])
	var angles: Array = light["sun_rotation_deg"]
	sun.rotation_degrees = Vector3(float(angles[0]), float(angles[1]), float(angles[2]))
	sun.shadow_enabled = false


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = ground_rect.size
	var ground := Traveler.gray_mesh(plane, _color(config["ground_color"]))
	ground.name = "GroundPlane"
	var centre := ground_rect.get_center()
	ground.position = Vector3(centre.x, 0.0, centre.y)
	$Ground.add_child(ground)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(ground_rect.size.x, 1.0, ground_rect.size.y)
	shape.shape = box
	shape.position = Vector3(centre.x, -0.5, centre.y)
	var body := StaticBody3D.new()
	body.add_child(shape)
	$Ground.add_child(body)


func _build_travelers() -> void:
	var colors: Dictionary = config["traveler_colors"]
	for id in GameState.TRAVELERS:
		var color := _color(colors[id])
		var traveler := Traveler.new()
		$Travelers.add_child(traveler)
		traveler.setup(id.capitalize(), color)
		traveler.bounds = walk_bounds()
		var spot: Vector2
		var dead := GameState.is_dead(id)
		if dead:  # lying on the ground beside the ring: the body's middle is at the data's offset
			var offset: Array = config["corpse"]["offsets"][id]
			var middle := fire_at + Vector2(float(offset[0]), float(offset[1]))
			var facing := float(config["corpse"]["facing_deg"][id])
			var along := Vector2(cos(deg_to_rad(facing)), -sin(deg_to_rad(facing)))  # the way a fallen body points: the node's +x
			spot = middle - along * float(config["corpse"]["length_m"]) / 2.0
			corpse_middles[id] = middle
			traveler.rotation_degrees.y = facing
			traveler.collision_layer = 0  # nobody bumps into it
		else:
			spot = Vector2(float(config["start"][id][0]), float(config["start"][id][1]))
			traveler.rotation_degrees.y = 180.0  # the front (-z) faces the camera
		traveler.global_position = Vector3(spot.x, 0.0, spot.y)
		traveler.get_node("Pivot").visible = false  # the capsule: the mannequin replaces it
		var view := BodyView.new()
		view.setup(_body_cfg, color)
		traveler.add_child(view)
		travelers[id] = traveler
		views[id] = view
		_apply_body(id, traveler, view)
	player = travelers[GameState.controlled]
	partner = travelers[GameState.partner_of(GameState.controlled)]
	p_ids = [GameState.controlled, GameState.partner_of(GameState.controlled)]
	for t in travelers.values():  # settle onto the ground before the first frame
		for i in 10:
			t.drive(Vector2.ZERO, 1.0 / 60.0)


## The mannequin of `id` from what GameState says they carry: the lost parts gone with a stump on
## the cut, a dead body missing what its death took and lying down, the bleeding.
func _apply_body(id: String, traveler: Node3D, view: Node3D) -> void:
	var state := BodyState.new(_disaster, RandomNumberGenerator.new())
	var carried := GameState.carried_of(id)
	state.import_state(carried["lost"])
	bodies[id] = state
	var lost := state.export_state()
	var first_cut := ""
	for part in lost:
		for side in lost[part]:
			view.remove_part(String(part), String(side))
			if _nested_in_lost(String(part), String(side), lost):
				continue
			for piece in view.pieces_for(String(part), String(side)):
				view.add_stump(piece)
				if first_cut == "":
					first_cut = piece
	if GameState.is_dead(id):
		var missing: Array = config["corpse"]["missing"].get(String(carried["death_cause"]), [])
		for i in missing.size():
			for piece in view.remove_part(String(missing[i]), ""):
				if i == 0:
					view.add_stump(piece)
		view.fall()  # on the ground, not sitting
		view.advance(view.fall_seconds() + 0.1)  # lying already
		_add_pool(id)
	elif first_cut != "":
		_add_drip(id, view, first_cut)


## True when `part` on `side` went with a bigger lost part (the hand with its arm).
func _nested_in_lost(part: String, side: String, lost: Dictionary) -> bool:
	for word in _disaster["words"]:
		var parent := String(word["part"])
		if not lost.has(parent) or not (word.get("nests", []) as Array).has(part):
			continue
		var sides: Array = lost[parent]
		if sides.has(side) or sides.has("") or side == "":
			return true
	return false


func _add_drip(id: String, view: Node3D, piece: String) -> void:
	var cfg: Dictionary = config["wounds"]["drip"]
	var def: Dictionary = _body_cfg["pieces"][piece]
	var at: Array = def["stump"] if def.has("stump") else def["at"]
	var drops := CPUParticles3D.new()
	drops.name = "Drip"
	drops.amount = int(cfg["amount"])
	drops.lifetime = float(cfg["lifetime_s"])
	drops.direction = Vector3.DOWN
	drops.spread = 12.0
	drops.initial_velocity_min = 0.0
	drops.initial_velocity_max = 0.3
	drops.gravity = Vector3(0.0, -2.0 * float(cfg["fall_m"]) / (float(cfg["lifetime_s"]) * float(cfg["lifetime_s"])), 0.0)
	var drop := SphereMesh.new()
	drop.radius = float(cfg["radius_m"])
	drop.height = 2.0 * float(cfg["radius_m"])
	drops.mesh = drop
	drops.mesh.material = _flat_material(_color(cfg["color"]))
	drops.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
	drops.emitting = true
	view.root.add_child(drops)
	drips[id] = drops


func _add_pool(id: String) -> void:
	var cfg: Dictionary = config["corpse"]["pool"]
	var disc := CylinderMesh.new()
	disc.top_radius = float(cfg["radius_m"])
	disc.bottom_radius = float(cfg["radius_m"])
	disc.height = float(cfg["height_m"])
	var pool := Traveler.gray_mesh(disc, _color(cfg["color"]))
	pool.name = "BloodPool"
	add_child(pool)
	var middle: Vector2 = corpse_middles[id]
	pool.global_position = Vector3(middle.x, float(cfg["height_m"]) / 2.0 + 0.004, middle.y)
	pools.append(pool)


## A spot of blood on the ground at the feet of every wounded standing traveler each every_m walked.
func _tick_trail() -> void:
	var cfg: Dictionary = config["wounds"]["trail"]
	for id in travelers:
		var here := _flat_of(travelers[id])
		var last: Vector2 = _trail_last.get(id, here)
		_trail_last[id] = here
		if GameState.is_downed(id) or not drips.has(id):  # (only a standing traveler who lost a part bleeds)
			continue
		if here.distance_to(last) <= float(cfg["max_step_m"]):  # (a jump, not a walk, leaves nothing)
			_trail_acc[id] = float(_trail_acc.get(id, 0.0)) + here.distance_to(last)
		while float(_trail_acc[id]) >= float(cfg["every_m"]):
			_trail_acc[id] = float(_trail_acc[id]) - float(cfg["every_m"])
			_add_trail_spot(here, cfg)


func _add_trail_spot(at: Vector2, cfg: Dictionary) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = float(cfg["radius_m"])
	disc.bottom_radius = float(cfg["radius_m"])
	disc.height = float(cfg["height_m"])
	var spot := Traveler.gray_mesh(disc, _color(cfg["color"]))
	spot.name = "BloodSpot"
	add_child(spot)
	spot.global_position = Vector3(at.x, float(cfg["height_m"]) / 2.0 + 0.002, at.y)
	trail_spots.append(spot)
	while trail_spots.size() > int(cfg["max"]):
		var old: MeshInstance3D = trail_spots.pop_front()
		old.queue_free()


## The trees and rocks: seeded, visual only, kept clear of the fire spot, the starts, the pot spots
## and the corpses, and apart from each other.
func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = camp_seed * 1000003 + 7
	var holder := Node3D.new()
	holder.name = "Scenery"
	add_child(holder)
	var keep_clear: Array[Dictionary] = [{"at": fire_at, "radius": float(config["fire_spot"]["place_radius_m"])}]  # (each scenery type adds its own clear_m)
	for id in GameState.TRAVELERS:
		keep_clear.append({"at": _flat_of(travelers[id]), "radius": 0.0})
	for spot in config["pot"]["spots"]:
		keep_clear.append({"at": Vector2(float(spot[0]), float(spot[1])), "radius": 0.0})
	var placed: Array[Vector2] = []
	var trees: Dictionary = config["trees"]
	var trunk := CylinderMesh.new()
	trunk.top_radius = float(trees["trunk_radius_m"]) * 0.8
	trunk.bottom_radius = float(trees["trunk_radius_m"])
	trunk.height = float(trees["trunk_height_m"])
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = float(trees["crown_radius_m"])
	crown.height = float(trees["crown_height_m"])
	var trunk_material := _flat_material(_color(trees["trunk_color"]))
	var crown_material := _flat_material(_color(trees["crown_color"]))
	var attempts := 0
	var made := 0
	while made < int(trees["count"]) and attempts < 600:
		attempts += 1
		var at := _scenery_spot(rng, keep_clear, placed, float(trees["min_spacing_m"]), float(trees["clear_m"]))
		if at.x < -1000.0:
			continue
		placed.append(at)
		made += 1
		var tree := Node3D.new()
		tree.name = "Tree%d" % made
		var stem := MeshInstance3D.new()
		stem.mesh = trunk
		stem.material_override = trunk_material
		stem.position.y = float(trees["trunk_height_m"]) / 2.0
		tree.add_child(stem)
		var top := MeshInstance3D.new()
		top.mesh = crown
		top.material_override = crown_material
		top.position.y = float(trees["trunk_height_m"]) + float(trees["crown_height_m"]) / 2.0 - 0.3
		tree.add_child(top)
		holder.add_child(tree)
		tree.position = Vector3(at.x, 0.0, at.y)
	var rocks: Dictionary = config["rocks"]
	var size_range: Array = rocks["size_m"]
	var rock_material := _flat_material(_color(rocks["color"]))
	attempts = 0
	made = 0
	while made < int(rocks["count"]) and attempts < 600:
		attempts += 1
		var at := _scenery_spot(rng, keep_clear, placed, 1.2, float(rocks["clear_m"]))
		if at.x < -1000.0:
			continue
		placed.append(at)
		made += 1
		var size := rng.randf_range(float(size_range[0]), float(size_range[1]))
		var box := BoxMesh.new()
		box.size = Vector3(size, size * 0.55, size * rng.randf_range(0.7, 1.0))
		var rock := MeshInstance3D.new()
		rock.name = "Rock%d" % made
		rock.mesh = box
		rock.material_override = rock_material
		holder.add_child(rock)
		rock.position = Vector3(at.x, box.size.y / 2.0, at.y)
		rock.rotation.y = rng.randf() * TAU


func _scenery_spot(rng: RandomNumberGenerator, keep_clear: Array[Dictionary], placed: Array[Vector2], spacing: float, clear: float) -> Vector2:
	var at := Vector2(rng.randf_range(0.5, stage_width - 0.5), rng.randf_range(-stage_depth / 2.0 + 0.5, stage_depth / 2.0 - 0.5))
	for area in keep_clear:
		if at.distance_to(area["at"]) < float(area["radius"]) + clear:
			return Vector2(-9999.0, -9999.0)
	for other in placed:
		if at.distance_to(other) < spacing:
			return Vector2(-9999.0, -9999.0)
	return at


## The unlit ring of stones with a patch of old ash in it.
func _build_fire_spot() -> void:
	var cfg: Dictionary = config["fire_spot"]
	var holder := Node3D.new()
	holder.name = "FireSpot"
	add_child(holder)
	holder.position = Vector3(fire_at.x, 0.0, fire_at.y)
	var size: Array = cfg["stone_size"]
	var stone := BoxMesh.new()
	stone.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
	var material := _flat_material(_color(cfg["stone_color"]))
	var count := int(cfg["stone_count"])
	for i in count:
		var angle := TAU * float(i) / float(count)
		var node := MeshInstance3D.new()
		node.name = "Stone%d" % i
		node.mesh = stone
		node.material_override = material
		node.position = Vector3(cos(angle), float(size[1]) / 2.0, sin(angle)) * float(cfg["ring_radius_m"])
		node.rotation.y = -angle
		holder.add_child(node)
	var ash := CylinderMesh.new()
	ash.top_radius = float(cfg["ash_radius_m"])
	ash.bottom_radius = float(cfg["ash_radius_m"])
	ash.height = 0.01
	var patch := Traveler.gray_mesh(ash, _color(cfg["ash_color"]))
	patch.name = "Ash"
	patch.position.y = 0.006
	holder.add_child(patch)


## The rocks of every pot spot (all alike) and the pot, under the rock of its own spot with its handle out.
func _build_pot() -> void:
	var cfg: Dictionary = config["pot"]
	var rock_cfg: Dictionary = cfg["rock"]
	var size: Array = rock_cfg["size_m"]
	var box := BoxMesh.new()
	box.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
	var material := _flat_material(_color(rock_cfg["color"]))
	for i in pot.spots.size():
		var rock := MeshInstance3D.new()
		rock.name = "PotRock%d" % i
		rock.mesh = box
		rock.material_override = material
		rock.position = Vector3(pot.spots[i].x, float(size[1]) / 2.0, pot.spots[i].y)
		add_child(rock)
		rock_nodes.append(rock)
	rock_node = rock_nodes[pot.spot_index]
	pot_node = Node3D.new()
	pot_node.name = "Pot"
	add_child(pot_node)
	var body_cfg: Dictionary = cfg["body"]
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = float(body_cfg["radius_m"])
	cylinder.bottom_radius = float(body_cfg["radius_m"]) * 0.9
	cylinder.height = float(body_cfg["height_m"])
	var pot_body := Traveler.gray_mesh(cylinder, _color(body_cfg["color"]))
	pot_body.name = "PotBody"
	pot_body.position.y = float(body_cfg["height_m"]) / 2.0
	pot_node.add_child(pot_body)
	var dent := SphereMesh.new()
	dent.radius = float(body_cfg["radius_m"]) * 0.45
	dent.height = dent.radius * 1.4
	var dent_node := Traveler.gray_mesh(dent, _color(body_cfg["dent_color"]))
	dent_node.name = "Dent"
	dent_node.position = Vector3(-float(body_cfg["radius_m"]) * 0.7, float(body_cfg["height_m"]) * 0.45, float(body_cfg["radius_m"]) * 0.55)
	pot_node.add_child(dent_node)
	var soot := CylinderMesh.new()
	soot.top_radius = float(body_cfg["radius_m"]) * 0.92
	soot.bottom_radius = float(body_cfg["radius_m"]) * 0.9
	soot.height = float(body_cfg["height_m"]) * 0.3
	var soot_node := Traveler.gray_mesh(soot, _color(body_cfg["soot_color"]))
	soot_node.name = "Soot"
	soot_node.position.y = float(body_cfg["height_m"]) * 0.15
	pot_node.add_child(soot_node)
	var handle_cfg: Dictionary = cfg["handle"]
	var handle_size: Array = handle_cfg["size_m"]
	var handle := BoxMesh.new()
	handle.size = Vector3(float(handle_size[0]), float(handle_size[1]), float(handle_size[2]))
	var handle_node := Traveler.gray_mesh(handle, _color(handle_cfg["color"]))
	handle_node.name = "Handle"
	var handle_at: Array = handle_cfg["at"]
	handle_node.position = Vector3(float(handle_at[0]), float(handle_at[1]), float(handle_at[2]))
	pot_node.add_child(handle_node)
	_sync_pot()


func _build_texts() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CampTexts"
	layer.layer = 8
	add_child(layer)
	var prompts: Dictionary = config["prompts"]
	prompt_label = _text_label("Prompt", int(prompts["font_size"]), _color(prompts["color"]), -110.0)
	layer.add_child(prompt_label)
	prompt_labels = {1: prompt_label}
	if is_coop():  # each player's prompt on their own half of the screen
		var second := _text_label("Prompt2", int(prompts["font_size"]), _color(prompts["color"]), -110.0)
		layer.add_child(second)
		prompt_labels[2] = second
		for num in [1, 2]:
			var label: Label = prompt_labels[num]
			label.anchor_left = 0.5 * (num - 1)
			label.anchor_right = 0.5 * num
			label.offset_left = 0.0
			label.offset_right = 0.0
	var line: Dictionary = config["pot"]["placed_line"]
	line_label = _text_label("Line", int(line["font_size"]), _color(line["color"]), -200.0)
	layer.add_child(line_label)


func _text_label(label_name: String, font_size: int, color: Color, top: float) -> Label:
	var label := Label.new()
	label.name = label_name
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	label.offset_top = top
	label.offset_left = -400.0
	label.offset_right = 400.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.visible = false
	return label


func _refresh_texts() -> void:
	if prompt_label == null:
		return
	for num in prompt_labels:
		var prompt := prompt_text(num)
		prompt_labels[num].text = prompt
		prompt_labels[num].visible = prompt != ""
	var line := line_text()
	line_label.text = line
	line_label.visible = line != ""


static func _flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material


static func _color(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))
