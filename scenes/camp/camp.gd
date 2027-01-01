extends Node3D
## The camp, walking phase only (K2a; the camp cooking scene roadmap §1-§4). A small flat
## top-down map in fixed dusk light with placeholder trees and rocks and an unlit ring of stones (the
## fire spot). The travelers arrive with what the eruption banked (hearts, backpack, tools, lost
## parts, the dead: GameState.begin_scene applies it). Wounds show on the mannequin (the disaster
## scene's body_view) with some bleeding; a dead traveler lies on the ground beside the ring and can do
## nothing. The pot lies under a rock at one of the data's spots; it is lifted, carried in the
## hands and placed on the fire spot (pot.gd).
##
## K2b: fuel (8 pickups at seeded spots, scenes/camp/layout.gd), the first note lying near the arrival
## point, the ring that takes fuel (or a burnable wooden tool, after asking) and lights the fire once the
## pot is on it and 4 fuel are in (fuel.gd). Lighting locks the controls, the living travelers walk to
## their seats and sit, then the camera drops to sitting level (a perspective camera low by the fire, mostly
## sky, the projection change hidden in a short fade). Seated, nobody walks; the backpack, the notebook
## and the pause menu still work. The sky clock (sky_clock.gd) runs from lighting, dusk to full night.
## No cooking, eating, helicopter or NPCs yet. No predators, letters, downed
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
## K3b: two cooks (a station for each living player, sharing the backpack and one pool of cookware,
## cookware_pool.gd) and a fire that burns down (burn.gd): each fuel burns 75 s, the lighting's 4 fuel
## 300 s, at most 8 fuel at once; either seated player may feed it (the list's "Feed the fire" row, or the
## backpack's place key on a fuel row). At 0 put_out() puts it out: both dishes freeze, the travelers
## stand up and walk, the camera rises, the sky clock runs on; 2 fuel on the ring light it again and the
## dishes go on. put_out(reason) and the signals fire_out / fire_relit are what the helicopter step uses.
##
## Launch arguments (after --): --coop, --seed=N (the pot's spot), --debug-kit (as in the animal
## scene), --debug-wounded (P1 without the left arm and hand, P2 without a cheek, 2 hearts each),
## --debug-dead (P2 dead by "neck", co-op), --debug-lit (start seated at a lit fire), --debug-sky=N
## (the sky clock runs N times faster), --debug-larder (3 of every camp ingredient, the tools, 2 dry branches)
## --debug-burn=N (the fire burns N times faster) and --debug-recipes (every camp note is in the notebook,
## no recipe completed). The dev aids only apply to a scene launched directly (no pending bank).
##
## K4a: recipe notes. The players cook only the recipes whose note is in the notebook. 3 or 4 of the data's
## random notes lie at seeded spots (layout.gd; a dead traveler guarantees one), picked up with interact. The
## scrap that is always found goes into the notebook through hand_over_scrap(). A dish whose
## missing part was guessed right completes its recipe for the scene (GameState.recipes_done): the traveler
## who writes it down is named, the note's page gains a line with what worked, and the recipe's missing part
## is known from then on.
##
## K4b: the visitor (visitor.gd, visitor_view.gd, visitor_hud.gd; data camp.walk.visitor). visitor.wait_s after the
## fire is first lit (counted only while it burns and no menu, backpack or notebook is open) she comes in from the dark,
## sits between the two seats and plays her lines as subtitles in the upper picture, never blocking anybody. Some lines
## spill acorns into the backpack; she hands the scrap over (it goes into the notebook through hand_over_scrap()) and
## wanders off (K7: she never falls asleep). Holding cancel visitor.skip.hold_s with no panel open makes her leave at
## once. The scrap goes into the notebook at no other time (a mountain with no visitor block hands it over at the first
## lighting). --debug-visitor=a: she comes after visitor.debug_wait_s.
##
## K5a: eating. A finished dish's panel offers "Eat now" or "Keep" (cook_station.gd); the backpack's place key on
## a dish row starts the same eating; "Who eats?" lists the living travelers (the player's own first; the question is
## skipped when only one lives). eating.gd owns every healing rule and the camp only calls it: hearts rise in the
## HUD, the part that grew back pops out of its stump on the mannequin (body_view.restore_part) and the bleeding at
## that cut stops (a returned arm without its hand bleeds at the wrist), a message names what happened with the
## part's Korean name from the data, 머루 막걸리 makes the eater dizzy (drift walking, a light camera sway seated; the
## animal scene's dizzy.gd), a downed traveler who is fed gets up (and sits at a lit fire). The mannequins sit with
## hips and knees bent on logs. --debug-dishes: one full dish of each recipe and one plain 군고구마 in the backpack.
##
## K5b: a full 시로미차 asks "Which part?" when the eater lost something (every part that can grow back, the blocked
## ones greyed with the reason; Cancel goes back and keeps the tea); a dead traveler is offered only the full 시로미차
## ("(dead)") and returns (_begin_return: twitch, the fatal part grows back with a big spurt, they stand up, and walk to
## their seat at a lit fire). GameState changes once, at the drink; the show only follows (camp.walk.revive). A plain dish
## shows the data's mark after its name. The recipe note for the 시로미차 also gives a 시로미 (camp.note_gifts). A downed
## traveler who is fed at a lit fire walks to the seat. --debug-dead=head|neck|belly|bleed_out picks the cause.
##
## K6a: the searchlight helicopter (threat.gd the clock, threat_view.gd the picture, threat_hud.gd the alert and the countdown,
## threat_sound.gd the rotor; data camp.walk.threat). From the first lighting it passes every ~30 s; about 1 pass in 3 is
## a sweep whose beam creeps down to the fire and spots it if it is lit and uncovered: then each living player's alert
## (cover / put out / keep cooking) takes the place of their panel and a 30 s countdown runs. Covering needs an umbrella
## (data), costs a use and freezes both dishes and the burn clock; putting the fire out is put_out(). At 0 the fire is
## caught: GameState.threat_caught counts it and, for now, a placeholder fades and restarts the scene (K6b).
## --debug-threat=N: a pass every N s, each a sweep, and one umbrella.
##
## K6b-1: being caught. GameState.threat_caught picks the punishment (data camp.walk.threat.punishments: the 1st catch the
## first, the 2nd the second, the 3rd and every later one the last) and the shared cutscene player (cutscene.gd the beats,
## cutscene_hud.gd the spoken line) plays it: controls locked, the panels, the alert and the countdown gone, the dishes
## dropped, the sky clock, the burn clock and the helicopter's clock stopped; the pause menu still works and freezes it.
## Holding interact or cancel (either player) skips to the fade. Every show ends in a fade and the normal scene restart.
## The arrest (arrest_view.gd) is the first; the gun (K6b-2, gun_view.gd the show, gun_plan.gd its script, gun_sound.gd its sounds)
## is the second; the nuke only speaks its line while the helicopter stays overhead (K6b-3). The visitor takes no part. --debug-punish=arrest|gun|nuke: that punishment starts 3 s after the
## lit fire is reached, without counting.
##
## K7: the end of the night (night.gd the votes, the wait and the bank text, night_sound.gd the crackle; data camp.walk.night and
## camp.cook.sleep). The cooking list's last row, "Go to sleep" (a second press chooses; in co-op every player who can act must
## choose it, the first waits and can cancel), and the night itself: at full night no new dish can be started and the camp is
## given up to wait_max_s to fall quiet (a dish, an eat question, a revival, a sweep), then an unfinished dish is dropped. A punishment
## that starts first wins. The ending (about 6 s: the living lie down by the fire, it sinks to embers, a crackle fades; skipped by holding
## interact or cancel as in the punishments) ends in a slow fade to black; the pending bank for night.next_id is stored once, at the
## start of that fade, and the black holds with the disaster win's hold text (--debug-carry lists what was banked).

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
const Layout := preload("res://scenes/camp/layout.gd")
const Fuel := preload("res://scenes/camp/fuel.gd")
const SkyClock := preload("res://scenes/camp/sky_clock.gd")
const SkyView := preload("res://scenes/camp/sky_view.gd")
const FireView := preload("res://scenes/camp/fire_view.gd")
const CampData := preload("res://scenes/camp/camp_data.gd")
const CookStation := preload("res://scenes/camp/cook_station.gd")
const CookView := preload("res://scenes/camp/cook_view.gd")
const CookProps := preload("res://scenes/camp/cook_props.gd")
const Notebook := preload("res://scenes/foraging/notebook.gd")
const Burn := preload("res://scenes/camp/burn.gd")
const CookwarePool := preload("res://scenes/camp/cookware_pool.gd")
const FireMeter := preload("res://scenes/camp/fire_meter.gd")
const Eating := preload("res://scenes/camp/eating.gd")
const Dizzy := preload("res://scenes/animals/dizzy.gd")
const Visitor := preload("res://scenes/camp/visitor.gd")
const VisitorView := preload("res://scenes/camp/visitor_view.gd")
const VisitorHud := preload("res://scenes/camp/visitor_hud.gd")
const Threat := preload("res://scenes/camp/threat.gd")
const ThreatView := preload("res://scenes/camp/threat_view.gd")
const ThreatHud := preload("res://scenes/camp/threat_hud.gd")
const ThreatSound := preload("res://scenes/camp/threat_sound.gd")
const Cutscene := preload("res://scenes/camp/cutscene.gd")
const CutsceneHud := preload("res://scenes/camp/cutscene_hud.gd")
const ArrestView := preload("res://scenes/camp/arrest_view.gd")
const GunView := preload("res://scenes/camp/gun_view.gd")
const NukeView := preload("res://scenes/camp/nuke_view.gd")
const RotorGain := preload("res://scenes/camp/rotor_gain.gd")
const Night := preload("res://scenes/camp/night.gd")
const NightSound := preload("res://scenes/camp/night_sound.gd")
const EndingHud := preload("res://scenes/foraging/ending_hud.gd")
const WinSequence := preload("res://scenes/disaster/win_sequence.gd")
const SfxFiles := preload("res://scenes/camp/sfx_files.gd")
const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

const SEED_KEY := "camp"
const VISITOR_ARG := "--debug-visitor"
const COOP_ARG := "--coop"
const KIT_ARG := "--debug-kit"
const WOUNDED_ARG := "--debug-wounded"
const DEAD_ARG := "--debug-dead"
const LIT_ARG := "--debug-lit"
const SKY_ARG := "--debug-sky"
const LARDER_ARG := "--debug-larder"
const BURN_ARG := "--debug-burn"
const RECIPES_ARG := "--debug-recipes"
const DISHES_ARG := "--debug-dishes"
const THREAT_ARG := "--debug-threat"
const PUNISH_ARG := "--debug-punish"
const CARRY_ARG := "--debug-carry"
## The states of the night: falling (full night: no new dish, the camp has wait_max_s to fall quiet), ending (the show) and black.
const NIGHT_FALLING := "falling"
const NIGHT_ENDING := "ending"
const NIGHT_BLACK := "black"
## The phases of the scene: walking (the top-down map), seating (lit; the living walk to their seats and
## sit), dropping (the camera comes down) and sitting (the sitting camera; nobody walks).
const WALK := "walk"
const SEATING := "seating"
const DROPPING := "dropping"
const SITTING := "sitting"

## Set by tests (and nothing else) before a scene is built: >= 0 fixes the seed (a --seed=N argument
## does the same when this is -1).
static var seed_override := -1
## Set by tests: act as the launch arguments.
static var debug_kit_override := false
static var debug_wounded_override := false
static var debug_dead_override := false
static var debug_lit_override := false
static var debug_larder_override := false
static var debug_recipes_override := false
## Set by tests: > 0 acts as --debug-sky=N.
static var debug_sky_override := 0.0
## Set by tests: > 0 acts as --debug-burn=N.
static var debug_burn_override := 0.0
## Set by tests: "a" acts as --debug-visitor=a.
static var debug_visitor_override := ""
## Set by tests (and nothing else): the camp has no visitor (the sections that are not about her).
static var visitor_off := false
## Set by tests (and nothing else): a finished dish goes straight to the backpack with no "Eat now / Keep" panel
## (the sections that are not about eating; test_camp_k5a turns the panel on).
static var eat_offer_off := false
## Set by tests (and nothing else): the camp has no helicopter (the sections that are not about it; test_camp_k6a turns it on).
static var threat_off := false
## Set by tests: > 0 acts as --debug-threat=N.
static var debug_threat_override := 0.0
## Set by tests: "arrest", "gun" or "nuke" acts as --debug-punish=<that>.
static var debug_punish_override := ""
## Set by tests (and nothing else): the camp has no end of the night and no "Go to sleep" row (the sections that are not
## about them; test_camp_k7 turns them on).
static var night_off := false
## Set by tests: act as --debug-carry (the black hold lists what was banked).
static var debug_carry_override := false
## Set by tests: act as --debug-dishes.
static var debug_dishes_override := false
## Set by tests: act as --debug-dead=<this cause> (head, neck, belly or bleed_out).
static var debug_dead_cause_override := ""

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
var layout: Dictionary = {}  ## Layout.build(): trees, rocks, fuel, note
var fuel  ## Fuel
var fuel_pickups: Array[Dictionary] = []  ## {id, at, node}: fuel still lying on the ground
var note_node: Node3D  ## the first note (null once taken)
var note_at := Vector2.ZERO
var note_taken := false
var recipe_note_pickups: Array[Dictionary] = []  ## {id, at, node}: recipe notes still lying on the ground (K4a)
var scenery_trees: Array[Node3D] = []
var scenery_rocks: Array[Node3D] = []
var fire_view  ## FireView
var sky_view  ## SkyView
var sky_clock  ## SkyClock
var is_lit := false
var phase := WALK
## Where each traveler sits (world, over x, z): the data's offsets from the fire spot. Set for both.
var seats: Dictionary = {}
## The travelers who sit (the living ones, at lighting) and who has reached their seat.
var sitters: Array[String] = []
var seated: Dictionary = {}  ## id -> true once on their seat
var fade_layer: CanvasLayer
var fade_rect: ColorRect
var glint: Node3D
var cook_cfg: Dictionary = {}  ## camp.cook
var stations: Dictionary = {}  ## player number -> CookStation (solo: 1; co-op: each living player's)
var cook_views: Dictionary = {}  ## player number -> CookView
var cook_props_of: Dictionary = {}  ## player number -> CookProps (that station's props)
var cook_props  ## CookProps of the first station
var pool  ## CookwarePool: the cookware the stations share
var burn  ## Burn: the fire's burning time
var fire_meter  ## FireMeter
var visitor  ## Visitor (K4b), or null (the data has none)
var visitor_view  ## VisitorView
var visitor_hud  ## VisitorHud
var threat_cfg: Dictionary = {}  ## camp.walk.threat
var threat  ## Threat (K6a), or null (the data has none, or the tests turned it off)
var threat_view  ## ThreatView
var threat_hud  ## ThreatHud
var rotor_player: AudioStreamPlayer  ## the helicopter's rotor (SFX bus)
var rotor_gain  ## RotorGain (K6b-3): the rotor's level, never sent to the player as a step
var rotor_on := false  ## the rotor is meant to sound now (not while a menu is open)
var covered := false  ## an umbrella stands over the fire: the dishes and the burn clock wait
var voice_player: AudioStreamPlayer  ## her voice lines (SFX bus)
var voice_started: Array[String] = []  ## ids of the voice files that were started
var voice_held := false  ## the voice waits (the fire is out)
var dizzy  ## Dizzy (the animal scene's): who the 머루 막걸리 made dizzy
var cut_drips: Dictionary = {}  ## id -> Array of {piece, node}: the bleeding at each cut of a wounded traveler
var _alert_closed: Dictionary = {}  ## K6a: player number -> true while they closed their alert with "Keep cooking"
var _alert_watch: Dictionary = {}  ## player number -> the step they were on when they closed it ({} = none)
var _alert_cursor: Dictionary = {}  ## player number -> the row their pointer is on
var _alert_back := false  ## the alert came back for the last of the countdown
var _alert_swallow: Dictionary = {}  ## player number -> the frame in which their alert went because of the other's choice (their press that frame is lost)
var punishing := false  ## K6b-1: a punishment is on show (controls locked, the clocks stopped)
var punish_id := ""  ## which one ("arrest", "gun", "nuke")
var cutscene  ## Cutscene: the shared player (null until a punishment began)
var cut_hud  ## CutsceneHud
var arrest_view  ## ArrestView
var gun_view  ## GunView (K6b-2): made the first time a gun show begins
var nuke_view  ## NukeView (K6b-3): made the first time the bomb falls
var punish_player: AudioStreamPlayer  ## the spoken line (SFX bus)
var punish_voice_started: Array[String] = []  ## ids of the voice files that were started
var _cut_held: Dictionary = {}  ## action -> true while a skip key (interact or cancel, either player) is held
var night  ## Night (K7): the votes, the wait at full night
var night_state := ""  ## "" | "falling" | "ending" | "black"
var night_cause := ""  ## "sleep" (everybody chose it) or "night" (the wait was over): why the ending began
var debug_carry := false  ## --debug-carry: the black hold lists what was banked (read once, when the camp is built)
var night_banked := false  ## the pending bank was stored (once per ending)
var night_hold := false  ## the black holds (no scene is mapped for the next id, or --debug-carry)
var ending_show  ## Cutscene: the ending's beats and fade (null until it begins)
var ending_hud: CanvasLayer  ## the black of the ending (foraging's EndingHud)
var crackle_player: AudioStreamPlayer  ## the embers' crackle (SFX bus)
var crackle_gain  ## RotorGain: the crackle's level, smoothed
var _ending_t := 0.0  ## seconds of the ending's beats so far
var _ending_lie: Dictionary = {}  ## id -> {from, from_yaw, to, to_yaw}: who lies down where
var _ending_sky_from := 0.0
var _ending_fire_from := 1.0
var _hold_win  ## WinSequence: only for its hold text and scene paths
var _punish_left := -1.0  ## --debug-punish: seconds until it starts (-1: not asked, or done)
var _punish_waiting := false  ## --debug-punish: the 3 s have not begun (the lit fire is not reached yet)
var _punish_want := ""  ## ...and which one (read once, when the scene is built)
var _crackle_dt := 0.0  ## seconds the crackle's level has not been stepped
var _threat_dt := 0.0  ## seconds the picture has not seen (the step adds its delta)
var _cuts_due: Dictionary = {}  ## id -> seconds until the cuts are worked out again (a part is still growing back)
var lit_once := false  ## the fire has been lit at least once (it may be out now)
var fuel_holder: Node3D
var _refills := 0  ## fuel pickups added after the first light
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
## K5b: a dead traveler's return is over: they stand (and walk to their seat at a lit fire).
signal traveler_returned(id: String)
## The pot went onto the fire spot for good.
signal pot_placed
## The fire was lit (controls lock, the travelers walk to their seats).
signal fire_lit
## The fire went out (the burning time ran out, or put_out() was called): why ("burned_down" or the caller's).
signal fire_out(reason: String)
## The fire was lit again after it went out (the travelers are walking to their seats).
signal fire_relit
## K6a: the helicopter's countdown ran out on a fire that could be seen (GameState.threat_caught is counted already).
signal caught
## The sky clock reached full night (the sleepy text shows and the wait for the camp to fall quiet begins).
signal night_full
## K7: the ending began (`cause` "sleep" or "night").
signal ending_started(cause: String)
## K7: the pending bank for `target` was stored (once per ending).
signal banked(target: String)

## A dish was cooked: the player number and DishRun's result ({status, item, recipe, completed, ...}).
@warning_ignore("unused_signal")
signal dish_cooked(num: int, result: Dictionary)

var _ui: Dictionary = {}
var _float_config: Dictionary = {}
var _body_cfg: Dictionary = {}
var _disaster: Dictionary = {}
var _trail_last: Dictionary = {}
var _trail_acc: Dictionary = {}
var _pad_of := {1: false, 2: false}  ## player number -> true while their last input was a gamepad's
var _slumped: Dictionary = {}  ## id -> true while a downed (not dead) body lies
var _returns: Dictionary = {}  ## K5b: id -> {t, stage, cause, yaw}: a dead traveler's return is on show (they cannot act yet)
var _dead_layers: Dictionary = {}  ## K5b: id -> the collision layer a corpse had before it was laid down
var _late_t: Dictionary = {}  ## K5b: id -> seconds a traveler has walked to their seat after the sitting began
var _cook_host: Dictionary = {}  ## the host every station is built with
var _line_text := ""
var _debug_blocked := false  ## a real arrival (a bank was waiting): the dev aids stay off
var _skip_hold: Dictionary = {}  ## player number -> seconds their cancel key has been held (no panel open)
var _voice_streams: Dictionary = {}  ## line id -> AudioStream, or null when there is no file
var _seat_t := 0.0
var _settle_left := 0.0
var _drop_t := 0.0
var _drop_stage := ""  ## "dive", "fade_out" or "fade_in" while dropping
var _drop_from := {}
var _glint_t := 0.0
var _seat_layers: Dictionary = {}  ## id -> the collision layer a traveler had before sitting
var _sit_camera_on := false
var _walk_far := 120.0  ## the walking camera's far plane
var _sun: DirectionalLight3D
var _sky_material: ProceduralSkyMaterial


func _ready() -> void:
	var mountain := Content.mountain(GameState.game_id)
	config = CampData.of_mountain(GameState.game_id).get("walk", {})
	if config.is_empty():
		push_error("No camp.walk data for %s" % GameState.game_id)
		return
	cook_cfg = CampData.of_mountain(GameState.game_id).get("cook", {})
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
	_give_debug_larder()
	_give_debug_recipes()
	_give_debug_dishes()
	_give_debug_threat()
	GameState.begin_scene(String(config["begin_id"]))  # a pending bank for this scene is applied here
	_choose_seed()
	layout = Layout.build(config, camp_seed, GameState.is_dead(GameState.TRAVELERS[0]) or GameState.is_dead(GameState.TRAVELERS[1]))
	fuel = Fuel.new(config["fuel"])
	burn = Burn.new(config["burn"])
	burn.speed = 1.0 if _debug_blocked else debug_factor(BURN_ARG, debug_burn_override)
	burn.warned.connect(_on_burn_warned)
	burn.out.connect(func() -> void: put_out("burned_down"))
	_walk_far = camera.far
	sky_clock = SkyClock.new(config["sky"])
	sky_clock.speed = 1.0 if _debug_blocked else debug_sky_factor()
	night = Night.new(config.get("night", {}))
	sky_clock.full.connect(func() -> void:
		_on_night_full()
		night_full.emit())
	note_at = layout["note"]
	pot = Pot.new(config["pot"], config["fire_spot"], camp_seed)
	for id in GameState.TRAVELERS:
		seats[id] = fire_at + Vector2(float(config["sit"]["seats"][id][0]), float(config["sit"]["seats"][id][1]))
	_build_ground()
	_build_travelers()
	_build_scenery()
	_build_fire_spot()
	_build_pot()
	_build_fuel()
	_build_note()
	_build_recipe_notes()
	_build_fire_view()
	_build_cook()
	_build_visitor()
	_build_threat()
	hearts_hud = HeartsHud.new()
	add_child(hearts_hud)
	hearts_hud.setup(_ui["hearts_hud"])
	fire_meter.attach(hearts_hud, float(cook_cfg["panel"]["top"]))
	dizzy = Dizzy.new(_dizzy_config())
	pause_menu = PauseMenu.new()
	pause_hud = PauseMenuHud.new()
	add_child(pause_hud)
	pause_hud.setup(pause_menu, _ui["pause_menu"])
	pause_hud.chosen.connect(_on_pause_chosen)
	backpack = Backpack.new()
	backpack.book.added_provider = note_added_lines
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
	backpack_hud.feed_handler = feed_from_backpack
	backpack_hud.eat_handler = eat_from_backpack
	backpack_hud.eat_texts = cook_cfg["eat"]
	revive_config = (Content.rules["revive"] as Dictionary).duplicate()
	revive_config["bleed_out_s"] = 0.0  # nobody bleeds out here
	revive = Revive.new(revive_config)
	revive_view = ReviveView.new()
	add_child(revive_view)
	revive_view.setup(revive_config)
	_build_texts()
	_build_fade()
	_build_night_nodes()
	GameState.traveler_downed.connect(_on_traveler_downed)
	_sync_downed()
	update_camera(0.0, true)
	_punish_want = debug_punish()
	_punish_waiting = _punish_want != ""
	if debug_lit_on() and not _debug_blocked:
		_start_debug_lit()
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
	_track_skip(event)
	_track_cut_hold(event)
	if event.is_action_pressed("pause"):
		open_pause_menu()
		get_viewport().set_input_as_handled()
	elif phase == SITTING and _cook_input(event):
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


## True if `id` stands and may act: not downed, not dead, and not in the middle of coming back (K5b).
func can_act(id: String) -> bool:
	return id != "" and travelers.has(id) and not GameState.is_downed(id) and not _returns.has(id)


## K5b: true while `id`'s return from the dead is on show.
func is_returning(id: String) -> bool:
	return _returns.has(id)


## The player number of traveler `id` in co-op (0 in solo or for nobody).
func player_of(id: String) -> int:
	return p_ids.find(id) + 1 if is_coop() and p_ids.has(id) else 0


## One tick of the map. Public so tests can drive it without a keyboard. While the pause menu or
## the backpack is open nobody walks. A downed or dead traveler never does.
func step(input: Vector2, delta: float, input2 := Vector2.ZERO) -> void:
	_sync_downed()  # first: control goes to a standing traveler before anybody is driven
	var menus_closed: bool = not pause_menu.is_open and not backpack.is_open
	_threat_dt += delta
	_crackle_dt += delta
	_sync_freeze()
	if not restarting and menus_closed:
		if punishing:
			_tick_punishment(delta)  # (K6b-1: only the show runs: no clock of the camp does)
		elif night_state == NIGHT_ENDING or night_state == NIGHT_BLACK:
			_tick_ending(delta)  # (K7: only the ending runs)
		else:
			_tick_world(input, delta, input2)
	_sync_downed()
	_tick_trail()
	_apply_sway()
	if phase == WALK:
		_keep_in_view()  # (against the view as it was: one who walks on into the edge is held there, the other is not dragged)
	if phase == WALK or phase == SEATING:
		update_camera(delta)
	_sync_pot()
	_ensure_fuel()
	_sync_fire()
	_sync_cook()
	_sync_visitor()
	_sync_threat()
	_sync_cutscene()
	_sync_night()
	revive_view.refresh(revive, _viewer(), _world_positions(), func(_x: float) -> float: return 0.0)
	_refresh_texts()


## The camp's own clocks and people for `delta` seconds (everything but a punishment's show).
func _tick_world(input: Vector2, delta: float, input2: Vector2) -> void:
	dizzy.tick(delta, true)
	_apply_dizzy()
	if phase == WALK:
		if is_coop():  # two players: each drives their own traveler, if it stands (a dead one's player does nothing)
			if can_act(p_ids[0]):
				travelers[p_ids[0]].drive(input, delta)
			if can_act(p_ids[1]):
				travelers[p_ids[1]].drive(input2, delta)
		else:
			if not GameState.is_downed(GameState.controlled):
				player.drive(input, delta)
			if can_act(GameState.partner_of(GameState.controlled)):
				partner.follow(player.global_position, float(config["partner_stop_distance"]), delta)
	else:
		_tick_lit(delta)
	_tick_revive(delta)
	_tick_visitor(delta)
	_tick_threat(delta)
	_tick_returns(delta)
	for id in views:
		views[id].advance(delta)
	_tick_cuts(delta)
	line_left = maxf(line_left - delta, 0.0)
	fuel.tick(delta, GameState.tools)
	_sync_suspension()
	for num in stations:
		stations[num].tick(delta)
	_tick_glint(delta)
	if is_lit:
		fire_view.advance(delta)
		if not covered:  # (an umbrella over the fire holds the burn clock)
			burn.advance(delta)  # (at 0 this calls put_out)
	if sky_clock.running:
		sky_clock.advance(delta)
		_apply_sky()
	_tick_debug_punish(delta)
	_tick_night(delta)


# ---- Dev aids ----

func debug_kit_on() -> bool:
	return debug_kit_override or OS.get_cmdline_user_args().has(KIT_ARG) or OS.get_cmdline_args().has(KIT_ARG)


func debug_wounded_on() -> bool:
	return debug_wounded_override or OS.get_cmdline_user_args().has(WOUNDED_ARG) or OS.get_cmdline_args().has(WOUNDED_ARG)


func debug_dead_on() -> bool:
	if debug_dead_override or debug_dead_cause_override != "" or OS.get_cmdline_user_args().has(DEAD_ARG) or OS.get_cmdline_args().has(DEAD_ARG):
		return true
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with(DEAD_ARG + "="):
			return true
	return false


## K5b: the cause --debug-dead gives the dead traveler: --debug-dead=<cause> if it is one of the data's, else the data's
## own (neck). A bad word is reported and ignored.
func debug_dead_cause() -> String:
	var dead: Dictionary = config["debug"]["dead"]
	var causes: Array = dead["causes"]
	if debug_dead_cause_override != "":
		return debug_dead_cause_override if causes.has(debug_dead_cause_override) else String(dead["cause"])
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with(DEAD_ARG + "="):
			var text: String = arg.substr(DEAD_ARG.length() + 1)
			if causes.has(text):
				return text
			push_error("%s needs one of %s (got '%s'): neck used" % [DEAD_ARG, ", ".join(PackedStringArray(causes)), text])
	return String(dead["cause"])


func debug_larder_on() -> bool:
	return debug_larder_override or OS.get_cmdline_user_args().has(LARDER_ARG) or OS.get_cmdline_args().has(LARDER_ARG)


func debug_recipes_on() -> bool:
	return debug_recipes_override or OS.get_cmdline_user_args().has(RECIPES_ARG) or OS.get_cmdline_args().has(RECIPES_ARG)


func debug_lit_on() -> bool:
	return debug_lit_override or OS.get_cmdline_user_args().has(LIT_ARG) or OS.get_cmdline_args().has(LIT_ARG)


## The sky clock's speed: N from --debug-sky=N (a number above 0), else 1.
func debug_sky_factor() -> float:
	return debug_factor(SKY_ARG, debug_sky_override)


## The fire's burning speed: N from --debug-burn=N (a number above 0), else 1.
func debug_burn_factor() -> float:
	return debug_factor(BURN_ARG, debug_burn_override)


func debug_factor(arg_name: String, override: float) -> float:
	if override > 0.0:
		return override
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for arg in args:
		if arg.begins_with(arg_name + "="):
			var text := arg.substr(arg_name.length() + 1)
			if text.is_valid_float() and float(text) > 0.0:
				return float(text)
			push_error("%s needs a number above 0 (got '%s'): ignored" % [arg_name, text])
	return 1.0


## --debug-wounded and --debug-dead: the carried state a real arrival would bring. P1 is the controlled
## traveler, P2 their partner. Not when a bank is waiting (a real arrival).
func _apply_debug_states() -> void:
	if GameState.has_pending_bank():
		_debug_blocked = true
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
		GameState.set_carried(p2, GameState.carried_of(p2)["lost"], debug_dead_cause())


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


## --debug-larder: some of every camp ingredient and the tools the recipes ask for, once per hike.
## Not when a bank is waiting (a real arrival).
func _give_debug_larder() -> void:
	if not debug_larder_on() or _debug_blocked or GameState.kits_given.has("camp_debug_larder"):
		return
	GameState.kits_given["camp_debug_larder"] = true
	var larder: Dictionary = cook_cfg["larder"]
	for id in CampData.of_mountain(GameState.game_id).get("ingredients", []):
		GameState.inventory.add(String(id), int(larder["count"]))
	for tool_id in larder["tools"]:
		GameState.tools.add(String(tool_id))
	for entry in larder.get("fuel", []):
		GameState.inventory.add(String(entry["item"]), int(entry["count"]))


## --debug-recipes: every note of the camp is in the notebook (nothing completed), once per hike. Not when
## a bank is waiting (a real arrival).
func _give_debug_recipes() -> void:
	if not debug_recipes_on() or _debug_blocked or GameState.kits_given.has("camp_debug_recipes"):
		return
	GameState.kits_given["camp_debug_recipes"] = true
	var ids: Array = [String(config["note"]["item"])]
	ids.append_array(CampData.note_links(_camp_block()).keys())
	for id in ids:
		if GameState.inventory.count(String(id)) < 1:
			GameState.inventory.add(String(id))


func debug_dishes_on() -> bool:
	return debug_dishes_override or OS.get_cmdline_user_args().has(DISHES_ARG) or OS.get_cmdline_args().has(DISHES_ARG)


## --debug-dishes: one full dish of every recipe and the plain ones the data lists, once per hike. Not when a bank is
## waiting (a real arrival).
func _give_debug_dishes() -> void:
	if not debug_dishes_on() or _debug_blocked or GameState.kits_given.has("camp_debug_dishes"):
		return
	GameState.kits_given["camp_debug_dishes"] = true
	var camp := _camp_block()
	for rid in camp.get("recipes", {}):
		GameState.inventory.add(String(camp["recipes"][rid]["items"]["full"]))
	for item in config["debug"]["dishes"]["plain"]:
		GameState.inventory.add(String(item))
	for item in config["debug"]["dishes"].get("extra_full", []):  # (K5b: a second full 시로미차)
		GameState.inventory.add(String(item))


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
## it down); else a downed traveler in range (revive), the pot (lift the rock, pick it up), the ring
## (put fuel on, burn a wooden tool, light the fire), the fuel or the note lying near, a dropped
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
	if _ring_interact(id, num):
		return true
	if _take_pickup(id):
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
		_show_line(String(line["text"]), float(line["show_s"]))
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
	var text := String(config["prompts"][action]) if action != "" else _site_prompt(num)
	if phase == SITTING:
		text = _cook_prompt(num)
	if text == "":
		return ""
	if is_coop():
		text = text.replace("{p1_pick}", "{p%d_pick}" % maxi(num, 1))
		return InputPrompts.fill(text, InputPrompts.DEVICE_PAD if _pad_of[maxi(num, 1)] else InputPrompts.DEVICE_KEYBOARD)
	return InputPrompts.fill(text)


## The line on show: after placing the pot, or after a note went to the notebook ("" once its seconds are over).
func line_text() -> String:
	return _line_text if line_left > 0.0 and not punishing and not night_locked() else ""


func _show_line(text: String, seconds: float) -> void:
	_line_text = text
	line_left = seconds
	_refresh_texts()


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
			var lift := float(config["fire"]["pot_lift_m"]) if is_lit else 0.0
			pot_node.global_position = Vector3(fire_at.x, float(config["fire_spot"]["stone_size"][1]) * 0.5 + lift, fire_at.y)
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


# ---- Cooking at the fire (K3a) ----

func _camp_block() -> Dictionary:
	return CampData.of_mountain(GameState.game_id)


## The recipes the players may cook: those whose note is in the notebook (data: camp.note_links), in the
## order of the camp's recipes.
func known_recipes() -> Array:
	return CampData.known_recipes(_camp_block(), Notebook.note_ids(GameState.inventory.items()))


## True if the recipe's missing part was guessed right this scene (it counts as given from then on).
func recipe_completed(recipe_id: String) -> bool:
	return GameState.is_recipe_done(recipe_id)


## The lines a notebook page adds below a note's own text: for each recipe the note teaches that was completed,
## "{dish}: {items}" with the Korean name of what worked. "" if none.
func note_added_lines(note_id: String) -> String:
	var cfg: Dictionary = config["recipe_notes"]
	var lines: Array[String] = []
	for recipe_id in CampData.note_links(_camp_block()).get(note_id, []):
		if not GameState.is_recipe_done(String(recipe_id)):
			continue
		var names: Array[String] = []
		for item in GameState.recipe_done_items(String(recipe_id)):
			names.append(GroundItems.name_of(String(item)))
		var dish := String(CampData.recipe(_camp_block(), String(recipe_id)).get("name_ko", recipe_id))
		lines.append(String(cfg["added"]).replace("{dish}", dish).replace("{items}", String(cfg["item_separator"]).join(names)))
	return "\n".join(lines)


## The traveler who writes a completed recipe down: the data's scribe, or the other one if the scribe is dead.
func scribe() -> String:
	var who := String(config["recipe_notes"]["written"]["scribe"])
	return GameState.partner_of(who) if GameState.is_dead(who) else who


## A dish was cooked and its missing part was right for the first time: the recipe is completed for the scene.
## True if it was new.
func _note_completion(result: Dictionary) -> bool:
	if not bool(result.get("completed", false)) or not GameState.complete_recipe(String(result["recipe"]), result.get("right_items", [])):
		return false
	var cfg: Dictionary = config["recipe_notes"]["written"]
	_show_line(String(cfg["text"]).replace("{who}", scribe().capitalize()), float(cfg["show_s"]))
	return true


## The scrap that is always found goes into the notebook, with a short line. The visitor calls it (she hands it
## over, or a skip gives it): the only way it gets there. False if the
## notebook has it already. `show_line` false: the caller shows the message.
func hand_over_scrap(show_line := true) -> bool:
	var cfg: Dictionary = config["recipe_notes"]
	if GameState.inventory.count(String(cfg["scrap"])) > 0:
		return false
	GameState.inventory.add(String(cfg["scrap"]))
	if show_line:
		_show_line(String(cfg["scrap_line"]["text"]), float(cfg["scrap_line"]["show_s"]))
	return true


## The cookware the camp can offer now: the pot once it is placed, and the camp's own.
func cookware_now() -> Array:
	var out: Array = []
	if pot != null and pot.is_placed():
		out.append("pot")
	out.append_array(cook_cfg["camp_cookware"])
	return out


func _build_cook() -> void:
	pool = CookwarePool.new(cook_cfg["cookware_counts"])
	var host := {
		"inventory": GameState.inventory,
		"tools": GameState.tools,
		"cookware": cookware_now,
		"known": known_recipes,
		"completed": recipe_completed,
		"name": func(item_id: String) -> String: return GroundItems.name_of(item_id),
		"pool": pool,
		"feed_info": feed_info,
		"feed": feed_fire,
		"threat_rows": Callable(self, "threat_rows"),
		"threat_pick": Callable(self, "_host_threat_pick"),
		"sleep_info": Callable(self, "sleep_info"),
		"sleep": Callable(self, "_host_sleep"),
		"sleep_cancel": Callable(self, "_host_sleep_cancel"),
		"night_block": Callable(self, "night_block"),
	}
	if not eat_offer_off:  # (K5a: a finished dish offers "Eat now / Keep")
		host["eaters"] = func(num: int, item_id: String) -> Array: return eaters(actor_of(num), item_id)
		host["eat"] = Callable(self, "_host_eat")
		host["who_label"] = who_label
	_cook_host = host
	var numbers: Array = [1, 2] if is_coop() else [1]
	for num in numbers:
		if is_coop() and GameState.is_dead(p_ids[num - 1]):  # a dead traveler's player has no station (until they return)
			continue
		_make_station(num)
	cook_props = cook_props_of[stations.keys()[0]] if not stations.is_empty() else null
	fire_meter = FireMeter.new()
	add_child(fire_meter)
	fire_meter.setup(cook_cfg["fire_meter"], burn.max_fuel)


## One player's station with its props and its panel (K3b; K5b: also for a traveler who came back).
func _make_station(num: int) -> void:
	var station = CookStation.new(cook_cfg, CampData.of_mountain(GameState.game_id), num, _cook_host)
	station.finished.connect(_on_dish_finished.bind(num))
	stations[num] = station
	var props = CookProps.new()
	props.setup(cook_cfg["props"])
	props.name = "CookProps%d" % num
	add_child(props)
	props.position = Vector3(fire_at.x, 0.0, fire_at.y)
	cook_props_of[num] = props
	var view = CookView.new()
	add_child(view)
	var pad_of_player: int = num
	view.setup(station, cook_cfg, _cook_host["name"], func() -> int: return InputPrompts.DEVICE_PAD if _pad_of[pad_of_player] else InputPrompts.DEVICE_KEYBOARD)
	cook_views[num] = view


## True while player `num`'s station may be used: seated at the burning fire, a traveler who can act.
func station_allowed(num: int) -> bool:
	return stations.has(num) and phase == SITTING and is_lit and not restarting and not punishing and not night_locked() and can_act(actor_of(num))


## Suspends the stations that may not be used now (a downed player's, or all of them while the fire is out
## or not yet lit); their dishes freeze where they stand and their panels close.
func _sync_suspension() -> void:
	for num in stations:
		stations[num].set_suspended(not station_allowed(num))


## Input for the stations: one verb per press of that player's own keys. Every station listens to its own
## player's actions and to no one else's, so two players cook side by side without crossing.
func _cook_input(event: InputEvent) -> bool:
	if restarting or punishing or night_locked() or pause_menu.is_open or backpack.is_open:
		return false
	_sync_suspension()
	for num in stations:
		var actions: Dictionary = cook_cfg["actions"][str(num)]
		for verb in ["done", "cancel", "interact", "up", "right", "down", "left"]:
			if InputPrompts.pressed(event, String(actions[verb])):
				if not station_allowed(num):
					return false
				if _alert_swallow.get(num, -1) == Engine.get_process_frames():
					return true
				if alert_open(num):  # (K6a: the helicopter's alert takes the keys of this player)
					return _alert_input(num, verb)
				var did: String = stations[num].handle(verb)
				_sync_cook()
				return did != ""
	return false


## The prompt that opens the cooking list ("" when the station is open or none may be used).
func _cook_prompt(num: int) -> String:
	var n := _num(num)
	if not station_allowed(n) or stations[n].is_open() or alert_open(n):
		return ""
	var open_text := String(cook_cfg["prompts"]["open"]).replace("{interact}", "{%s}" % String(cook_cfg["actions"][str(n)]["interact"]))
	var wish := String(sleep_info(n).get("note", ""))
	return open_text + "\n" + wish if wish != "" else open_text


func _sync_cook() -> void:
	if stations.is_empty():
		return
	_sync_suspension()
	var cooking: Dictionary = {}
	var shown: Dictionary = {}  ## player number -> the prop in use
	var order: Array = stations.keys()
	order.sort()
	for num in order:
		var st = stations[num]
		st.sync_items()
		if st.is_cooking() and not st.suspended:
			cooking[actor_of(num)] = true
		cook_views[num].yielded = alert_open(num)  # (K6a: the alert has this half of the screen)
		cook_views[num].refresh()
		var prop_id: String = "" if st.suspended else st.active_prop()
		cook_props_of[num].set_active(prop_id)
		var shift := Vector3.ZERO
		if prop_id != "" and shown.values().has(prop_id):  # the same prop as the other station's: beside it
			var by: Array = cook_cfg["props"]["shared_shift"]
			shift = Vector3(float(by[0]), 0.0, float(by[1]))
		cook_props_of[num].position = Vector3(fire_at.x, 0.0, fire_at.y) + shift
		shown[num] = prop_id
	for id in views:
		views[id].set_working(cooking.has(id), float(cook_cfg["arms"]["deg"]), float(cook_cfg["arms"]["hz"]))
	_sync_fire()


func _on_dish_finished(result: Dictionary, num: int) -> void:
	_note_completion(result)
	var item := String(result["item"])
	var id := actor_of(num)
	var lift := Vector3(0.0, float(config["float_lift_m"]) - 1.0, 0.0)
	FloatLabel.make(self, "+1 %s" % GroundItems.name_of(item), travelers[id].global_position + lift, _float_config)
	dish_cooked.emit(num, result)


# ---- The visitor (K4b) ----

## --debug-visitor=a ("" otherwise, and for a real arrival): she comes after debug_wait_s. (K7: there is no exit B.)
func debug_visitor_mode() -> String:
	if _debug_blocked:
		return ""
	if debug_visitor_override == "a":
		return "a"
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with(VISITOR_ARG + "="):
			var text: String = arg.substr(VISITOR_ARG.length() + 1)
			if text == "a":
				return text
			push_error("%s needs a (got '%s'): ignored" % [VISITOR_ARG, text])
	return ""


func _build_visitor() -> void:
	var cfg: Dictionary = config.get("visitor", {})
	if cfg.is_empty() or visitor_off:
		return
	visitor = Visitor.new(cfg, _voice_length)
	visitor_view = VisitorView.new()
	add_child(visitor_view)
	visitor_view.setup(cfg, fire_at)
	visitor_hud = VisitorHud.new()
	add_child(visitor_hud)
	visitor_hud.setup(cfg["subtitle"])
	voice_player = AudioStreamPlayer.new()
	voice_player.name = "Voice"
	voice_player.bus = Settings.BUS_SFX
	add_child(voice_player)
	visitor.arrived.connect(func() -> void: visitor_view.arrive(float(cfg["arrive_s"])))
	visitor.pose_changed.connect(func(pose: String, seconds: float) -> void: visitor_view.set_pose(pose, seconds))
	visitor.line_started.connect(_on_visitor_line)
	visitor.acorns_spilled.connect(_on_visitor_acorns)
	visitor.scrap_handed.connect(_on_visitor_scrap)
	visitor.skipped.connect(_stop_voice)
	visitor.departed.connect(_on_visitor_departed)


## The subtitle language the seller uses ("en": the English one, "ko": the Korean one), from the data's path.
func visitor_lang() -> String:
	return _lang_at(config["visitor"]["lang_from"])


## The line on show as the subtitle ("" when none): the stage direction in the language of the setting.
func visitor_subtitle() -> String:
	if visitor == null or visitor.line.is_empty():
		return ""
	return String(visitor.line[visitor_lang()])


## Where she sits (x, z).
func visitor_seat() -> Vector2:
	return fire_at + Vector2(float(config["visitor"]["seat"][0]), float(config["visitor"]["seat"][1]))


func _tick_visitor(delta: float) -> void:
	if visitor == null:
		return
	_tick_skip_hold(delta)
	if not is_lit:  # (the wait and the act stop while the fire is out)
		return
	visitor.advance(delta)
	visitor_view.advance(delta)


## The picture of her: the subtitle, the hint, the voice paused with the fire.
func _sync_visitor() -> void:
	if visitor == null:
		return
	var acting: bool = is_lit and visitor.is_acting() and not restarting and not punishing and not night_locked()
	var hint := ""
	if acting and visitor.can_skip() and phase == SITTING:
		var skip: Dictionary = config["visitor"]["skip"]
		hint = InputPrompts.fill(String(skip["hint_coop"] if is_coop() else skip["hint"]))
	visitor_hud.show_texts(visitor_subtitle() if acting else "", hint, get_viewport().get_visible_rect().size)
	voice_held = not is_lit
	voice_player.stream_paused = voice_held


## True if she is acting now, so the subtitle shows (not while the fire is out).
func visitor_on_show() -> bool:
	return visitor != null and is_lit and visitor.is_acting()


func _on_visitor_line(line: Dictionary, _seconds: float) -> void:
	_stop_voice()
	var stream := _voice_stream(String(line["id"]))
	if stream == null:
		return
	voice_player.stream = stream
	voice_started.append(String(line["id"]))
	if not Music.skips_playback():
		voice_player.play()


func _stop_voice() -> void:
	if voice_player != null:
		voice_player.stop()


## The voice file of line `id` (config audio_dir + id + audio_ext), or null if there is none. A missing file
## is not an error.
func _voice_stream(id: String) -> AudioStream:
	if _voice_streams.has(id):
		return _voice_streams[id]
	var cfg: Dictionary = config["visitor"]
	var path := String(cfg["audio_dir"]) + id + String(cfg["audio_ext"])
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	_voice_streams[id] = stream
	return stream


func _voice_length(id: String) -> float:
	var stream := _voice_stream(id)
	return stream.get_length() if stream != null else 0.0


## The acorns from her bag go into the backpack, with a small tumble and a floating "+2 도토리".
func _on_visitor_acorns(item: String, count: int) -> void:
	GameState.inventory.add(item, count)
	visitor_view.spill(count)
	var seat := visitor_seat()
	FloatLabel.make(self, "+%d %s" % [count, GroundItems.name_of(item)], Vector3(seat.x, float(config["float_lift_m"]) - 0.6, seat.y), _float_config)


## The scrap is handed over (or taken, or its time ran out): it goes into the notebook, off the ground.
func _on_visitor_scrap() -> void:
	hand_over_scrap()


func _on_visitor_departed() -> void:
	_stop_voice()
	visitor_view.vanish()


## Skips her act (she leaves at once). True if it could.
func visitor_skip() -> bool:
	_skip_hold.clear()
	return visitor != null and is_lit and visitor.skip()


## A press of a player's cancel key with no panel open starts a hold; its release ends it.
func _track_skip(event: InputEvent) -> void:
	if visitor == null:
		return
	var closed: bool = not backpack.is_open and not pause_menu.is_open and not restarting
	for num in stations:
		var action := String(cook_cfg["actions"][str(num)]["cancel"])
		if event.is_action_pressed(action):
			if closed and visitor.can_skip() and station_allowed(num) and not stations[num].is_open() and not alert_open(num) and not _skip_hold.has(num):
				_skip_hold[num] = 0.0
		elif event.is_action_released(action):
			_skip_hold.erase(num)


## Seconds of held cancel keys: skip.hold_s of either player's skips her act.
func _tick_skip_hold(delta: float) -> void:
	for num in _skip_hold.keys():
		if not station_allowed(num) or stations[num].is_open() or not visitor.can_skip():
			_skip_hold.erase(num)
			continue
		_skip_hold[num] = float(_skip_hold[num]) + delta
		if float(_skip_hold[num]) >= float(config["visitor"]["skip"]["hold_s"]) - 0.0001:
			visitor_skip()
			return


## Restart scene: she and what she brought are gone (the backpack is the scene start's again).
func _visitor_clear() -> void:
	if visitor == null:
		return
	_skip_hold.clear()
	_stop_voice()
	visitor.dismiss()
	visitor_view.vanish()
	for node in visitor_view.acorn_nodes:
		if is_instance_valid(node):
			node.queue_free()
	visitor_view.acorn_nodes.clear()
	visitor_hud.show_texts("", "", get_viewport().get_visible_rect().size)


# ---- The helicopter (K6a) ----

## --debug-threat=N: a pass every N seconds, each one a sweep (0: not asked, or a real arrival).
func threat_debug_every() -> float:
	if _debug_blocked:
		return 0.0
	if debug_threat_override > 0.0:
		return debug_threat_override
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with(THREAT_ARG + "="):
			var text: String = arg.substr(THREAT_ARG.length() + 1)
			if text.is_valid_float() and float(text) > 0.0:
				return float(text)
			push_error("%s needs a number above 0 (got '%s'): ignored" % [THREAT_ARG, text])
	return 0.0


## --debug-threat also gives the tool that covers the fire, once per hike (before the scene-start snapshot).
func _give_debug_threat() -> void:
	var cfg: Dictionary = config.get("threat", {})
	if cfg.is_empty() or threat_off or threat_debug_every() <= 0.0 or GameState.kits_given.has("camp_debug_threat"):
		return
	GameState.kits_given["camp_debug_threat"] = true
	for i in int(cfg["debug"]["count"]):
		GameState.tools.add(String(cfg["debug"]["item"]))


func _build_threat() -> void:
	var cfg: Dictionary = config.get("threat", {})
	if cfg.is_empty() or threat_off:
		return
	threat_cfg = cfg
	threat = Threat.new(cfg, camp_seed, threat_debug_every())
	threat.creep_started.connect(_on_threat_creep)
	threat.spotted.connect(_on_threat_spotted)
	threat.caught.connect(_on_threat_caught)
	threat.left.connect(_on_threat_left)
	fire_out.connect(func(_reason: String) -> void: threat.hide())  # (a fire that goes out, however it does, is hidden)
	threat_view = ThreatView.new()
	add_child(threat_view)
	threat_view.setup(cfg["look"], fire_at)
	threat_hud = ThreatHud.new()
	add_child(threat_hud)
	threat_hud.setup(cfg, cook_cfg, func(num: int) -> Rect2: return cook_views[num].area())
	threat_hud.chosen.connect(_on_alert_pressed)
	rotor_player = AudioStreamPlayer.new()
	rotor_player.name = "Rotor"
	rotor_player.bus = Settings.BUS_SFX
	rotor_player.stream = SfxFiles.stream(String(cfg["sfx"]["rotor_id"]), cfg["sfx"], Callable(self, "_made_rotor"), true)
	rotor_gain = RotorGain.new(cfg["sound"])
	rotor_player.volume_db = rotor_gain.db
	add_child(rotor_player)


## The made rotor (an own recording, helicopter_loop in the sfx folder, is used instead when there is one).
func _made_rotor() -> AudioStream:
	return ThreatSound.make(threat_cfg["sound"])


## True while a lit fire has nothing over it (the one thing the beam can find).
func threat_exposed() -> bool:
	return is_lit and not covered


## True while a sweep's beam creeps or rests and the fire is there to be hidden: the hiding choices are open.
func threat_hiding_open() -> bool:
	return threat != null and threat.is_sweep_live() and threat_exposed() and not restarting and not punishing and not night_locked()


## The two hiding choices as rows: {id, text, ok, reason} ([] when they are not open).
func threat_rows(_num := 0) -> Array:
	if not threat_hiding_open():
		return []
	var texts: Dictionary = threat_cfg["texts"]
	var has := cover_tool_uid() > 0
	return [
		{"id": "cover", "text": String(texts["cover"]), "ok": has, "reason": "" if has else String(texts["no_cover"]).replace("{item}", cover_name())},
		{"id": "out", "text": String(texts["out"]), "ok": true, "reason": ""},
	]


func _host_threat_pick(num: int, id: String) -> Dictionary:
	return threat_choose(id, num)


## The name of the tool that covers the fire, as the game shows it.
func cover_name() -> String:
	return GroundItems.name_of(String((threat_cfg["cover"]["items"] as Array)[0]))


## The uid of the tool that would cover the fire now (the equipped one if it does, else the first that does), 0 if
## there is none. Both players share the belt.
func cover_tool_uid() -> int:
	if threat == null:
		return 0
	var items: Array = threat_cfg["cover"]["items"]
	var need := int(threat_cfg["cover"]["uses"])
	var equipped: Dictionary = GameState.tools.equipped()
	if not equipped.is_empty() and items.has(equipped["id"]) and int(equipped["uses"]) >= need:
		return int(equipped["uid"])
	for entry in GameState.tools.tools():
		if items.has(entry["id"]) and int(entry["uses"]) >= need:
			return int(entry["uid"])
	return 0


## Player `num` hides the fire: "cover" (the umbrella goes over it: it costs a use; with none this says so) or "out"
## (put_out). The first choice of either player counts for both; a later one finds the choice gone. {ok, text}.
func threat_choose(id: String, num := 1) -> Dictionary:
	if not threat_hiding_open():
		return {"ok": false, "text": ""}
	var texts: Dictionary = threat_cfg["texts"]
	for n in stations:  # (a press of the other player in this same frame meant the alert that has just gone: it is not a new press)
		if alert_open(n):
			_alert_swallow[n] = Engine.get_process_frames()
	match id:
		"cover":
			var uid := cover_tool_uid()
			if uid == 0:
				return {"ok": false, "text": String(texts["no_cover"]).replace("{item}", cover_name())}
			var tool_id := String(GameState.tools.get_tool(uid)["id"])
			GameState.tools.spend(uid, int(threat_cfg["cover"]["uses"]))
			backpack_hud.set_tools(GameState.tools)
			covered = true
			fire_view.set_dim(float(threat_cfg["cover"]["dim"]))
			_sync_freeze()
			var who := actor_of(num)
			if travelers.has(who):
				FloatLabel.make(self, String(texts["cover_float"]).replace("{item}", GroundItems.name_of(tool_id)), travelers[who].global_position + Vector3(0.0, float(config["float_lift_m"]), 0.0), _float_config)
			_show_line(String(texts["covered_line"]), float(texts["covered_show_s"]))
			threat.hide()
			_sync_threat()
			return {"ok": true, "text": ""}
		"out":
			var done := put_out("threat")  # (its fire_out hides the fire from the helicopter)
			_sync_threat()
			return {"ok": done, "text": ""}
	return {"ok": false, "text": ""}


## The cover comes off and the dishes go on.
func _uncover() -> void:
	if not covered:
		return
	covered = false
	if fire_view != null:
		fire_view.set_dim(1.0)
	_sync_freeze()


func _sync_freeze() -> void:
	var menus_closed: bool = not pause_menu.is_open and not backpack.is_open
	for num in stations:  # (a menu, a restart or an umbrella over the fire freezes the gauge, the cues and the stones' heat)
		stations[num].set_frozen(not menus_closed or restarting or punishing or covered or night_locked())


func _tick_threat(delta: float) -> void:
	if threat == null:
		return
	threat.advance(delta, threat_exposed())
	for num in _alert_watch.keys():  # a closed alert comes back when its player's step has ended
		var seen: Dictionary = _alert_watch[num]
		if bool(_alert_closed.get(num, false)) and not seen.is_empty() and _step_sig(int(num)) != seen:
			_alert_closed[num] = false
	if threat.phase == Threat.SPOTTED and not _alert_back and threat.count_left <= float(threat_cfg["alert_back_s"]):
		_alert_back = true  # ...and when the last alert_back_s of the countdown begin
		_alert_closed.clear()
		_alert_watch.clear()


## Which step of which dish player `num` is on ({} if none is cooking): the alert watches it change.
func _step_sig(num: int) -> Dictionary:
	if not stations.has(num) or not stations[num].is_cooking():
		return {}
	return {"recipe": stations[num].recipe_id, "step": stations[num].run.step_index}


func _on_threat_creep() -> void:
	_alert_closed.clear()
	_alert_watch.clear()
	_alert_cursor.clear()
	_alert_back = false


func _on_threat_spotted() -> void:
	_alert_back = false  # (an alert closed in the creep stays closed until its step ends or the countdown's last seconds)


func _on_threat_left() -> void:
	_uncover()
	_alert_closed.clear()
	_alert_watch.clear()
	_alert_cursor.clear()
	_alert_back = false


func _on_threat_caught() -> void:
	GameState.threat_caught += 1
	begin_punishment(punishment_for(GameState.threat_caught))
	caught.emit()


## Restart scene: the helicopter and all it did are gone.
func _threat_clear() -> void:
	if threat == null:
		return
	threat.reset()
	covered = false
	if fire_view != null:
		fire_view.set_dim(1.0)
	threat_view.hide_all()
	rotor_player.stop()
	rotor_gain.reset()
	rotor_on = false
	_alert_closed.clear()
	_alert_watch.clear()
	_alert_cursor.clear()
	_alert_swallow.clear()
	_alert_back = false
	for num in cook_views:
		cook_views[num].yielded = false
	threat_hud.refresh({})


# ---- The punishments (K6b-1) ----

## The cutscene data (camp.walk.threat.cutscene); {} when the mountain has none.
func cutscene_cfg() -> Dictionary:
	return (config.get("threat", {}) as Dictionary).get("cutscene", {})


## The punishment of the `count`th time the fire was caught: the data's list in order, the last one for every later catch.
func punishment_for(count: int) -> String:
	var list: Array = config["threat"]["punishments"]
	return String(list[clampi(count, 1, list.size()) - 1])


## --debug-punish=arrest|gun|nuke: that punishment ("" when not asked, a real arrival, or the word is none of the data's).
func debug_punish() -> String:
	if _debug_blocked or config.get("threat", {}).is_empty():
		return ""
	var list: Array = config["threat"]["punishments"]
	if debug_punish_override != "":
		return debug_punish_override if list.has(debug_punish_override) else ""
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with(PUNISH_ARG + "="):
			var text: String = arg.substr(PUNISH_ARG.length() + 1)
			if list.has(text):
				return text
			push_error("%s needs one of %s (got '%s'): ignored" % [PUNISH_ARG, ", ".join(PackedStringArray(list)), text])
	return ""


## --debug-punish: debug_wait_s after the lit fire is reached (seated at it) the punishment starts, uncounted.
func _tick_debug_punish(delta: float) -> void:
	if not _punish_waiting or restarting or punishing or not is_lit or phase != SITTING:
		return
	if _punish_left < 0.0:
		_punish_left = float(cutscene_cfg()["debug_wait_s"])
	_punish_left -= delta
	if _punish_left <= 0.0:
		_punish_waiting = false
		_punish_left = -1.0
		begin_punishment(_punish_want)


## Starts punishment `id` ("arrest", "gun" or "nuke"): the controls lock, the panels and the alert go, the dishes are dropped,
## the clocks stop and the show plays; it ends in the fade and Restart scene. False if one is on already, the fire is not
## lit, or the data has no such show. It does not count (GameState.threat_caught is the caller's).
func begin_punishment(id: String) -> bool:
	var cfg := cutscene_cfg()
	if cfg.is_empty() or punishing or restarting or night_locked() or not is_lit or not (config["threat"]["punishments"] as Array).has(id):
		return false
	_ensure_cutscene()
	night.clear_votes()  # (a punishment that starts wins over sleep)
	punishing = true
	punish_id = id
	_stop_voice()  # (the visitor's voice: she takes no part)
	_skip_hold.clear()
	_cut_held.clear()
	_complete_returns()
	_force_sitting()
	if threat != null:
		threat.force_caught()  # (a real catch is there already: the helicopter stays overhead for the dev aid too)
	for num in stations:  # (the dishes are dropped: the scene start's backpack comes back with the restart)
		stations[num].reset()
	pool.clear()
	line_left = 0.0
	if id == "arrest":
		arrest_view.begin(arrest_plan())
	if id == "gun":
		_begin_gun()
	if id == "nuke":
		_begin_nuke()
	cutscene = Cutscene.new(cfg, cfg["lines"], Callable(self, "_cut_length"))
	cutscene.beat_started.connect(_on_cut_beat)
	cutscene.fade_started.connect(_on_cut_fade)
	cutscene.line_started.connect(_on_cut_line)
	cutscene.line_ended.connect(_on_cut_line_end)
	cutscene.start(cfg["shows"][id]["beats"])
	_sync_freeze()
	_sync_cook()
	_sync_threat()
	_refresh_texts()
	return true


## The nodes a show needs, made the first time one begins.
func _ensure_cut_hud() -> void:
	if cut_hud != null:
		return
	var cfg := cutscene_cfg()
	cut_hud = CutsceneHud.new()
	add_child(cut_hud)
	cut_hud.setup(cfg["subtitle"])
	punish_player = AudioStreamPlayer.new()
	punish_player.name = "Punish"
	punish_player.bus = Settings.BUS_SFX
	add_child(punish_player)


func _ensure_cutscene() -> void:
	if arrest_view != null:
		return
	var cfg := cutscene_cfg()
	_ensure_cut_hud()
	arrest_view = ArrestView.new()
	add_child(arrest_view)
	arrest_view.setup(cfg["shows"]["arrest"], fire_at, {"travelers": travelers, "views": views, "stand": Callable(self, "_stand"), "trail": Callable(self, "_drag_spot")})


## A traveler whose return from the dead is on show is brought to its end at once (they stand, whole again but for what
## they lost before): the officers take them as anyone who stands.
func _complete_returns() -> void:
	for id in _returns.keys():
		var rec: Dictionary = _returns[id]
		if String(rec["stage"]) == "twitch":
			rec["stage"] = "grow"
			_return_grow(String(id), rec)
		if String(rec["stage"]) == "grow":
			rec["stage"] = "rise"
			_return_rise(String(id))
		travelers[id].rotation.y = PI
		views[id].advance(float(config["revive"]["grow_s"]) + float(config["revive"]["rise_s"]) + 1.0)
		_finish_return(String(id))


## A show needs the sitting camera and the living on their seats: a catch that comes in the middle of a seating gets it at once.
func _force_sitting() -> void:
	if phase == SITTING:
		return
	for id in GameState.TRAVELERS:
		if can_act(id) and not seated.has(id):
			_snap_to_seat(id)
			views[id].advance(float(config["sit"]["sit_s"]) + 0.1)
			if not sitters.has(id):
				sitters.append(id)
	if not _sit_camera_on:
		_enter_sit_camera()
	fade_rect.color.a = 0.0
	_drop_stage = ""
	phase = SITTING


## Who each officer pair takes and how: id -> {id, mode "stand" | "lie", side -1 | 1, at, start, cuff {part, sides}, drag {part,
## side}}. A traveler who is dead or downed lies where they are (their cuffs go on there and they are dragged off); anyone
## else stands. Cuffs go on the first part of the data's cuff_order they still have (the hands, else the arms, the legs, the
## neck); a body is dragged by the first of drag_order it still has.
func arrest_plan() -> Dictionary:
	var spec: Dictionary = cutscene_cfg()["shows"]["arrest"]
	var plan := {}
	var used := {}  # (each officer pair takes one traveler: the side they are on, or the other if the first traveler has it)
	for id in GameState.TRAVELERS:
		var lying := GameState.is_dead(id) or GameState.is_downed(id)
		var start := _flat_of(travelers[id])
		var at: Vector2 = corpse_middles[id] if GameState.is_dead(id) and corpse_middles.has(id) else start
		var ref_x := at.x if absf(at.x - fire_at.x) > 0.01 else (seats[id] as Vector2).x
		var side := 1 if ref_x >= fire_at.x else -1
		if used.has(side):
			side = -side
		used[side] = true
		plan[id] = {"id": id, "mode": "lie" if lying else "stand", "side": side,
			"at": at, "start": start, "cuff": _part_by_order(id, spec["cuff_order"], true), "drag": _part_by_order(id, spec["drag_order"], false)}
	return plan


## The first part of `order` that `id` still has: {part, sides: [...]} (all the sides still there); with `all` false {part, side}
## (the first side there). {part: "", ...} when nothing is left.
func _part_by_order(id: String, order: Array, all: bool) -> Dictionary:
	var view = views[id]
	var pieces: Dictionary = _body_cfg["part_pieces"]
	for part in order:
		if String(part) == "collar":  # (what is held by when nothing else is left: the body always has one)
			return {"part": "collar", "sides": [""]} if all else {"part": "collar", "side": ""}
		var sides: Array = []
		for side in (["left", "right"] if pieces.get(part) is Dictionary else [""]):
			for piece in view.pieces_for(String(part), String(side)):
				if view.piece_visible(piece):
					sides.append(side)
					break
		if not sides.is_empty():
			return {"part": String(part), "sides": sides} if all else {"part": String(part), "side": String(sides[0])}
	return {"part": "", "sides": []} if all else {"part": "", "side": ""}


## A spot of blood where a body is dragged.
func _drag_spot(at: Vector2) -> void:
	_add_trail_spot(at, config["wounds"]["trail"])


## One tick of the show: only the bodies, the fire's flames and the show's own clock go on.
func _tick_punishment(delta: float) -> void:
	for id in views:
		views[id].advance(delta)
	_tick_cuts(delta)
	fire_view.advance(delta)
	cutscene.hold(delta, not _cut_held.is_empty())
	cutscene.advance(delta)
	if arrest_view != null and punish_id == "arrest" and cutscene.state == Cutscene.PLAYING:
		arrest_view.apply(cutscene.beat_id(), cutscene.beat_u(), delta)
	if gun_view != null and punish_id == "gun" and cutscene.state == Cutscene.PLAYING:
		gun_view.apply(cutscene.beat_id(), cutscene.beat_u(), delta)
	if nuke_view != null and punish_id == "nuke" and cutscene.state == Cutscene.PLAYING:
		nuke_view.apply(cutscene.beat_id(), cutscene.beat_u(), delta)
	fade_rect.color.a = cutscene.fade_u()
	if cutscene.state == Cutscene.DONE:
		fade_rect.color.a = 1.0
		_restart()
		restarting = get_tree().current_scene == self  # (a reload is on its way; else the scene goes on)


func _on_cut_beat(id: String, seconds: float) -> void:
	if arrest_view != null and punish_id == "arrest":
		if arrest_view.beat != "":
			arrest_view.apply(arrest_view.beat, 1.0, 0.0)  # (the beat that ended is brought to its end)
		arrest_view.enter_beat(id, seconds)
	if gun_view != null and punish_id == "gun":
		if gun_view.beat != "":
			gun_view.apply(gun_view.beat, 1.0, 0.0)
		gun_view.enter_beat(id, seconds)
	if nuke_view != null and punish_id == "nuke":
		if nuke_view.beat != "":
			nuke_view.apply(nuke_view.beat, 1.0, 0.0)
		nuke_view.enter_beat(id, seconds)


## The fade begins (the show is over, or it was skipped): the gun falls silent.
func _on_cut_fade() -> void:
	if gun_view != null and punish_id == "gun":
		gun_view.halt()
	if nuke_view != null and punish_id == "nuke":
		nuke_view.halt()


## K6b-2: the gun show begins: the rig goes on the helicopter and the script is worked out from the bodies as they are now.
func _begin_gun() -> void:
	if threat_view == null:
		return
	if gun_view == null:
		gun_view = GunView.new()
		add_child(gun_view)
		var nests := {}
		for word in _disaster["words"]:
			nests[String(word["part"])] = word.get("nests", [])
		gun_view.setup(cutscene_cfg()["shows"]["gun"], fire_at, {"ids": Array(GameState.TRAVELERS), "travelers": travelers, "views": views, "seats": seats,
			"part_pieces": _body_cfg["part_pieces"], "nests": nests, "lying": Callable(self, "_gun_lying"), "pot": Callable(self, "_gun_pot"),
			"visitor": Callable(self, "_gun_visitor"), "pose": Callable(self, "_gun_pose"), "rumble": Callable(self, "_gun_rumble")})
	gun_view.begin(threat_view.heli, camp_seed)


## K6b-3: the bomb show begins: the travelers, the helicopter, the camera and the sky are handed to it.
func _begin_nuke() -> void:
	if threat_view == null:
		return
	if nuke_view == null:
		nuke_view = NukeView.new()
		add_child(nuke_view)
		nuke_view.setup(cutscene_cfg()["shows"]["nuke"], fire_at, {"ids": Array(GameState.TRAVELERS), "travelers": travelers, "views": views,
			"part_pieces": _body_cfg["part_pieces"], "camera": camera, "heli": Callable(self, "_nuke_heli"), "pose": Callable(self, "_gun_pose"),
			"light": Callable(threat_view, "set_light"), "gone": Callable(threat_view, "set_gone"), "voice_stop": Callable(self, "_nuke_voice_stop"),
			"visitor": Callable(self, "_nuke_visitor"), "debris": Callable(self, "_nuke_debris"), "lying": Callable(self, "_gun_lying"),
			"sky": Callable(self, "_nuke_sky"), "rumble": Callable(self, "_gun_rumble"), "restore_camera": Callable(self, "_nuke_restore_camera")},
			config["threat"]["sfx"])
	nuke_view.begin(camp_seed)


func _nuke_heli() -> Node3D:
	return threat_view.heli


func _nuke_voice_stop() -> void:
	if punish_player != null:
		punish_player.stop()


var _nuke_visitor_was := false


func _nuke_visitor(hidden: bool) -> void:
	if visitor_view == null:
		return
	if hidden:
		_nuke_visitor_was = visitor_view.visible
		visitor_view.visible = false
	else:
		visitor_view.visible = _nuke_visitor_was


## What the bomb moves: the log seats and the pot.
func _nuke_debris() -> Array:
	var out: Array = []
	for id in GameState.TRAVELERS:
		var seat := get_node_or_null("Seat_" + String(id))
		if seat is Node3D:
			out.append(seat)
	if pot_node != null:
		out.append(pot_node)
	return out


## The camp's own sky for the distant view: its stars (the same mesh and material) and the colour of its horizon.
func _nuke_sky() -> Dictionary:
	var horizon := Color(0.05, 0.04, 0.08)
	if sky_clock != null and sky_clock.running:
		horizon = sky_clock.state()["horizon"]
	return {"stars": sky_view.stars if sky_view != null else null, "horizon": horizon}


func _nuke_restore_camera() -> void:
	camera.make_current()


func _gun_lying(id: String) -> bool:
	return GameState.is_dead(id) or GameState.is_downed(id)


func _gun_pot() -> Vector3:
	return pot_node.global_position if pot_node != null else Vector3(fire_at.x, 0.3, fire_at.y)


## Where the visitor is (x, z) while she is there, awake or asleep; null while she is not.
func _gun_visitor() -> Variant:
	if visitor_view != null and visitor_view.visible:
		return visitor_view.position_xz()
	return null


func _gun_pose(pos: Vector3, yaw: float) -> void:
	threat_view.set_override(pos, yaw)


func _gun_rumble(strength: float, ms: int) -> void:
	for id in GameState.TRAVELERS:
		Vibration.rumble(strength, ms, Vibration.device_for(String(id)))


func _on_cut_line(line: Dictionary, _seconds: float) -> void:
	if punish_player == null:
		return
	punish_player.stop()
	var stream := _cut_stream(String(line["id"]))
	if stream == null:
		return
	punish_player.stream = stream
	punish_voice_started.append(String(line["id"]))
	if not Music.skips_playback():
		punish_player.play()


func _on_cut_line_end(_line: Dictionary) -> void:
	if punish_player != null:
		punish_player.stop()


## The voice file of a spoken line (the data's audio_dir + id + audio_ext), or null if there is none: silent, and not an error.
func _cut_stream(id: String) -> AudioStream:
	if _voice_streams.has(id):
		return _voice_streams[id]
	var cfg := cutscene_cfg()
	var path := String(cfg["audio_dir"]) + id + String(cfg["audio_ext"])
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	_voice_streams[id] = stream
	return stream


func _cut_length(id: String) -> float:
	var stream := _cut_stream(id)
	return stream.get_length() if stream != null else 0.0


## The subtitle language of the spoken lines ("en": the English beneath the Korean, "ko": the Korean alone).
func cutscene_lang() -> String:
	return _lang_at(cutscene_cfg()["lang_from"])


func _lang_at(path: Array) -> String:
	var node: Variant = Content.mountain(GameState.game_id)
	for key in path:
		node = (node as Dictionary).get(key, {}) if node is Dictionary else {}
	return "ko" if node is String and node == "ko" else "en"


## The spoken line, its hint and the voice follow the show (and the menus: the voice waits while one is open).
func _sync_cutscene() -> void:
	if cut_hud == null:
		return
	var ko := ""
	var en := ""
	var hint := ""
	if punishing and cutscene != null and not restarting:
		if not cutscene.line.is_empty():
			ko = String(cutscene.line["ko"])
			en = String(cutscene.line["en"]) if cutscene_lang() == "en" else ""
		if cutscene.can_skip():
			var skip: Dictionary = cutscene_cfg()["skip"]
			hint = InputPrompts.fill(String(skip["hint_coop"] if is_coop() else skip["hint"]))
	elif night_state == NIGHT_ENDING and ending_show != null and not restarting and ending_show.can_skip():
		var night_skip: Dictionary = night_cfg()["ending"]["skip"]
		hint = InputPrompts.fill(String(night_skip["hint_coop"] if is_coop() else night_skip["hint"]))
	cut_hud.show_line(ko, en, hint, get_viewport().get_visible_rect().size)
	punish_player.stream_paused = pause_menu.is_open or backpack.is_open
	if gun_view != null:
		gun_view.set_paused(pause_menu.is_open or backpack.is_open)
	if nuke_view != null:
		nuke_view.set_paused(pause_menu.is_open or backpack.is_open)


## A press of interact or cancel (either player's) starts a hold; its release ends it.
func _track_cut_hold(event: InputEvent) -> void:
	if not punishing and night_state != NIGHT_ENDING:
		return
	for num in ([1, 2] if is_coop() else [1]):
		for verb in ["interact", "cancel"]:
			var action := String(cook_cfg["actions"][str(num)][verb])
			if event.is_action_pressed(action):
				_cut_held[action] = true
			elif event.is_action_released(action):
				_cut_held.erase(action)


## Restart scene: a show on its way ends and everything it put in the scene goes.
func _cutscene_clear() -> void:
	punishing = false
	punish_id = ""
	cutscene = null
	_cut_held.clear()
	if punish_player != null:
		punish_player.stop()
	if arrest_view != null:
		arrest_view.clear()
	if gun_view != null:
		gun_view.clear()
	if nuke_view != null:
		nuke_view.clear()
	if threat_view != null:
		threat_view.clear_override()
	if cut_hud != null:
		cut_hud.show_line("", "", "", get_viewport().get_visible_rect().size)


# ---- Sleep and the end of the night (K7) ----

## camp.walk.night ({} when the mountain has none).
func night_cfg() -> Dictionary:
	return config.get("night", {})


## True while the camp has an end of the night and a "Go to sleep" row (data, and the tests did not turn it off).
func night_on() -> bool:
	return not night_off and not night_cfg().is_empty()


## True while the ending is on or over: the panels are closed and the controls locked.
func night_locked() -> bool:
	return night_state == NIGHT_ENDING or night_state == NIGHT_BLACK


func debug_carry_on() -> bool:
	return debug_carry


## A sweep is on: the beam is crossing, creeping or resting, or the helicopter is circling or leaving (the alert and the countdown included).
func threat_sweep_on() -> bool:
	return threat != null and threat.sweep and threat.phase != Threat.IDLE


## A revival is on: a dead traveler's return, or the channel of a revive.
func revival_on() -> bool:
	return not _returns.is_empty() or (revive != null and revive.is_channeling())


## The players who can act, by number: the ones who have to choose "Go to sleep" (a dead or downed traveler's player does not).
func sleep_voters() -> Array[int]:
	var out: Array[int] = []
	var numbers: Array = stations.keys()
	numbers.sort()
	for num in numbers:
		if can_act(actor_of(int(num))):
			out.append(int(num))
	return out


## Why player `num` can't choose to sleep now ("" if they can): a dish of theirs running, a sweep or its countdown, a revival, the fire out.
func sleep_reason(num: int) -> String:
	if not night_on():
		return ""
	var reasons: Dictionary = cook_cfg["sleep"]["reasons"]
	if stations.has(num) and (stations[num] as CookStation).is_cooking():
		return String(reasons["dish"])
	if threat_sweep_on():
		return String(reasons["sweep"])
	if revival_on():
		return String(reasons["revival"])
	if not is_lit:
		return String(reasons["fire_out"])
	return ""


## The last row of player `num`'s list: {show, ok, reason, voted, note}. `voted`: they chose it and wait for the other player;
## `note`: "<name> wants to sleep." when the other has chosen and they have not.
func sleep_info(num := 0) -> Dictionary:
	var n := _num(num)
	var none := {"show": false, "ok": false, "reason": "", "voted": false, "note": ""}
	if not night_on() or not stations.has(n) or restarting or punishing or night_locked() or not can_act(actor_of(n)):
		return none
	var texts: Dictionary = cook_cfg["sleep"]
	var reason := sleep_reason(n)
	var voted: bool = night.has_vote(n)
	var note := ""
	if not voted:
		var others: Array[int] = night.wanting(n, sleep_voters())
		if not others.is_empty():
			note = String(texts["wants"]).replace("{who}", actor_of(others[0]).capitalize())
	return {"show": true, "ok": reason == "", "reason": reason, "voted": voted, "note": note}


## Player `num` chose "Go to sleep" (the second press). {result: "going" | "waiting" | "refused" | "", text}: with every player who can act
## in, the ending begins; else they wait.
func sleep_press(num := 0) -> Dictionary:
	var n := _num(num)
	var info := sleep_info(n)
	if not bool(info["show"]):
		return {"result": "", "text": ""}
	if not bool(info["ok"]):
		return {"result": "refused", "text": String(info["reason"])}
	night.vote(n)
	var voters := sleep_voters()
	if night.all_in(voters):
		_begin_ending("sleep")
		return {"result": "going", "text": ""}
	var who := ""
	for other in voters:
		if not night.has_vote(other):
			who = actor_of(other).capitalize()
			break
	return {"result": "waiting", "text": String(cook_cfg["sleep"]["waiting"]).replace("{who}", who)}


## The waiting player changes their mind.
func sleep_cancel(num := 0) -> bool:
	return night.cancel(_num(num))


func _host_sleep(num: int) -> Dictionary:
	return sleep_press(num)


func _host_sleep_cancel(num: int) -> void:
	sleep_cancel(num)


## Why no new dish can be started ("" if one can): the night is full.
func night_block() -> String:
	if night_state == NIGHT_FALLING or night_locked():
		return String(night_cfg().get("no_dish", ""))
	return ""


## Nothing runs that the night waits for: no dish, no eat question, no revival, no sweep.
func night_idle() -> bool:
	for num in stations:
		var st: CookStation = stations[num]
		if st.is_cooking() or st.is_offering():
			return false
	return not revival_on() and not threat_sweep_on()


## The sky clock reached full night: the sleepy text shows, no new dish can be started, and the camp is given its time to fall quiet.
func _on_night_full() -> void:
	if not night_on() or night_state != "" or night_locked() or restarting:
		return
	night_state = NIGHT_FALLING
	night.clear_votes()
	night.begin_wait()
	var sleepy: Dictionary = night_cfg()["sleepy"]
	_show_line(String(sleepy["text"]), float(sleepy["show_s"]))
	for num in stations:
		stations[num].changed.emit()


func _tick_night(delta: float) -> void:
	if not night_on() or night_locked():
		return
	var voters := sleep_voters()
	if not night.votes.is_empty():
		night.prune(voters)
		for num in night.votes.keys():
			var why := sleep_reason(int(num))
			if why != "":  # (something began that stops them: their choice is off)
				night.cancel(int(num))
				if stations.has(num):
					stations[num].note(why)
		if night.all_in(voters):
			_begin_ending("sleep")
			return
	var verdict: String = night.tick_wait(delta, night_idle())
	if verdict == "timeout":
		_night_drop()
	if verdict != "":
		_begin_ending("night")


## The time is up: a dish that is not finished is dropped (what went in is gone, what did not is kept), an eat question closes with the dish kept,
## a revive stops and a return on show is brought to its end.
func _night_drop() -> void:
	for num in stations:
		var st: CookStation = stations[num]
		st.abort()
		if st.is_offering():
			st.keep()
	if revive != null and revive.is_channeling():
		revive.cancel()
	_complete_returns()


## The ending begins (`cause` "sleep" or "night"): panels close, controls lock, the show plays. False if it can't (it is on, a punishment is, a restart is).
func _begin_ending(cause: String) -> bool:
	if not night_on() or night_locked() or restarting or punishing:
		return false
	var cfg: Dictionary = night_cfg()["ending"]
	night_cause = cause
	night_state = NIGHT_ENDING
	night.stop_wait()
	night.clear_votes()
	_stop_punish_voice()
	if visitor != null:  # (she leaves at once, with what she had to give)
		visitor.skip()
		visitor_view.vanish()
		visitor_hud.show_texts("", "", get_viewport().get_visible_rect().size)
	_stop_voice()
	_complete_returns()
	if revive != null and revive.is_channeling():
		revive.cancel()
	for num in stations:
		stations[num].reset()
	pool.clear()
	if phase == SEATING or phase == DROPPING:
		_force_sitting()
	_night_threat_off()
	dizzy.left.clear()
	_skip_hold.clear()
	_cut_held.clear()
	line_left = 0.0
	Music.fade_out(float(Content.mountain(GameState.game_id).get("music", {}).get("change_fade_s", 2.0)))
	_ending_t = 0.0
	_ending_lie.clear()
	var lie: Dictionary = cfg["lie"]
	var out_of_fire := not is_lit  # (the fire is out or being fetched for: they lie down where they are)
	for id in GameState.TRAVELERS:
		if GameState.is_dead(id) or GameState.is_downed(id):
			continue  # (a body that lies stays where it is)
		var traveler: Node3D = travelers[id]
		var from := _flat_of(traveler)
		var to := from
		var to_yaw := traveler.rotation.y
		if not out_of_fire:
			var offset: Array = lie["offsets"][id]
			var facing := float(lie["facing_deg"][id])
			var along := Vector2(cos(deg_to_rad(facing)), -sin(deg_to_rad(facing)))
			to = fire_at + Vector2(float(offset[0]), float(offset[1])) - along * float(lie["length_m"]) / 2.0
			to_yaw = deg_to_rad(facing)
		_ending_lie[id] = {"from": from, "from_yaw": traveler.rotation.y, "to": to, "to_yaw": to_yaw}
		if seated.has(id):
			_stand(id)
		views[id].stand()
		views[id].fall()
	seated.clear()
	sitters.clear()
	_ending_sky_from = sky_clock.elapsed
	_ending_fire_from = fire_view.strength
	ending_show = Cutscene.new(cfg, {}, Callable())
	ending_show.beat_started.connect(_on_ending_beat)
	ending_show.fade_started.connect(_on_ending_fade)
	ending_show.start(cfg["beats"])
	if not Music.skips_playback() and crackle_player != null:
		crackle_player.play()
	_sync_cook()
	_sync_threat()
	_refresh_texts()
	ending_started.emit(cause)
	return true


## Everything of the camp that stops the night (the helicopter, the alerts, the cover): gone, the rotor fading out as it does when it leaves.
func _night_threat_off() -> void:
	if threat == null:
		return
	threat.reset()
	_uncover()
	threat_view.hide_all()
	_alert_closed.clear()
	_alert_watch.clear()
	_alert_cursor.clear()
	_alert_swallow.clear()
	_alert_back = false
	for num in cook_views:
		cook_views[num].yielded = false
	threat_hud.refresh({})


func _stop_punish_voice() -> void:
	if punish_player != null:
		punish_player.stop()


## One tick of the ending: the bodies, the fire's flames and the show's own clock go on; nothing else of the camp does.
func _tick_ending(delta: float) -> void:
	if night_state != NIGHT_ENDING or ending_show == null:
		return
	for id in views:
		views[id].advance(delta)
	_tick_cuts(delta)
	if fire_view != null:
		fire_view.advance(delta)
	ending_show.hold(delta, not _cut_held.is_empty())
	ending_show.advance(delta)
	if ending_show.state == Cutscene.PLAYING:
		_ending_t += delta
		_apply_ending(false)
	ending_hud.set_alpha(ending_show.fade_u())
	if ending_show.state == Cutscene.DONE:
		_ending_black()


## The lying, the fire and the sky at the ending's time (`final`: the end of it, as a skip or the fade gets it).
func _apply_ending(final: bool) -> void:
	var cfg: Dictionary = night_cfg()["ending"]
	var total := maxf(ending_show.total_s(), 0.001)
	var u_all := 1.0 if final else clampf(_ending_t / total, 0.0, 1.0)
	var u_lie := 1.0 if final else smoothstep(0.0, 1.0, clampf(_ending_t / maxf(float(cfg["lie"]["move_s"]), 0.001), 0.0, 1.0))
	for id in _ending_lie:
		var rec: Dictionary = _ending_lie[id]
		var at: Vector2 = (rec["from"] as Vector2).lerp(rec["to"], u_lie)
		var node: Node3D = travelers[id]
		node.global_position = Vector3(at.x, node.global_position.y, at.y)
		node.rotation.y = lerp_angle(float(rec["from_yaw"]), float(rec["to_yaw"]), u_lie)
	if fire_view != null and fire_view.burning:
		fire_view.set_strength(lerpf(_ending_fire_from, 0.0, u_all))
	if sky_clock.running:
		sky_clock.elapsed = lerpf(_ending_sky_from, sky_clock.duration_s, u_all)
		_apply_sky()


func _on_ending_beat(_id: String, _seconds: float) -> void:
	pass  # (the fire sinks all through the beats and is embers when the fade begins)


## The flames and the light go, the ash glows.
func _ending_embers() -> void:
	if fire_view != null and fire_view.burning:
		fire_view.extinguish()


## The fade begins (the beats are over, or they were skipped): the bodies lie, the fire is embers, the sky is full night, and the bank is stored.
func _on_ending_fade() -> void:
	_apply_ending(true)
	_ending_embers()
	_night_bank()


## The pending bank for the next scene, once: what the travelers carry out. Loose fuel is thrown away (the data's flag); the caught count is cleared.
func _night_bank() -> void:
	if night_banked:
		return
	night_banked = true
	GameState.threat_caught = 0
	GameState.store_pending_bank(String(night_cfg()["next_id"]))
	if bool(night_cfg()["bank"].get("drop_fuel", false)):
		GameState.pending_bank["inventory"] = Night.without_fuel(GameState.pending_bank["inventory"], config["fuel"]["items"])
	banked.emit(String(night_cfg()["next_id"]))


## The screen is black: the next scene, or the hold line if none is built (or --debug-carry asks for the hold).
func _ending_black() -> void:
	if night_state == NIGHT_BLACK:
		return
	night_state = NIGHT_BLACK
	ending_hud.set_alpha(1.0)
	var target := String(night_cfg()["next_id"])
	var path: String = _hold_win.scene_path(target)
	if path == "" or debug_carry_on():
		night_hold = true
		ending_hud.show_line(_hold_win.hold_text(target))
		if debug_carry_on():
			ending_hud.show_carry(carry_report(GameState.pending_bank))
		return
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(path)


## --debug-carry: what the pending bank holds, as lines (hearts, lost parts, death, dishes, notes, recipes, tools).
func carry_report(bank: Dictionary) -> String:
	return Night.report(bank, _camp_block(), GameState.units_per_heart(), Array(GameState.TRAVELERS), Callable(Notebook, "is_note"))


## The nodes of the ending: the black, the crackle and the hold text's source.
func _build_night_nodes() -> void:
	debug_carry = debug_carry_override or OS.get_cmdline_user_args().has(CARRY_ARG) or OS.get_cmdline_args().has(CARRY_ARG)
	if night_cfg().is_empty():
		return
	var hold: Variant = Content.mountain(GameState.game_id)
	for key in night_cfg().get("hold_from", []):
		hold = (hold as Dictionary).get(key, {}) if hold is Dictionary else {}
	var hold_cfg: Dictionary = hold if hold is Dictionary and not (hold as Dictionary).is_empty() else {"hold_text": "next: %s (not built)", "hold_font_size": 18, "hold_color": [0.62, 0.62, 0.66], "scene_paths": {}}
	_hold_win = WinSequence.new(hold_cfg)
	ending_hud = EndingHud.new()
	add_child(ending_hud)
	ending_hud.setup(hold_cfg)
	ending_hud.name = "NightBlack"  # (setup names it EndingHud; the camp has none of the foraging scene's ending)
	var sound: Dictionary = night_cfg()["ending"]["sound"]
	crackle_player = AudioStreamPlayer.new()
	crackle_player.name = "Crackle"
	crackle_player.bus = Settings.BUS_SFX
	crackle_player.stream = NightSound.make(sound)
	crackle_gain = RotorGain.new(sound)
	crackle_player.volume_db = crackle_gain.db
	add_child(crackle_player)
	if not cutscene_cfg().is_empty():
		_ensure_cut_hud()  # (the skip hint)


## What the ending's sound does every step: the crackle's level follows the ending, rises from silence and falls away on the fade.
func _sync_night() -> void:
	if crackle_player == null:
		return
	var menus_open: bool = pause_menu.is_open or backpack.is_open
	crackle_player.stream_paused = menus_open
	var sound: Dictionary = night_cfg()["ending"]["sound"]
	var on: bool = night_state == NIGHT_ENDING and ending_show != null and ending_show.state == Cutscene.PLAYING
	if night_state == NIGHT_ENDING and ending_show != null and ending_show.state == Cutscene.FADING:
		on = ending_show.fade_u() < 0.85
	var u := clampf(_ending_t / maxf(ending_show.total_s(), 0.001), 0.0, 1.0) if ending_show != null else 0.0
	var goal := lerpf(float(sound["start_db"]), float(sound["end_db"]), u)
	if not menus_open:
		crackle_gain.step(goal, on, _crackle_dt)
	_crackle_dt = 0.0
	crackle_player.volume_db = crackle_gain.db
	if not on and crackle_player.playing and crackle_gain.silent():
		crackle_player.stop()


## Restart scene: the night and its ending are gone, what the ending banked is thrown away, the black goes.
func _night_clear() -> void:
	night_state = ""
	night_cause = ""
	night_banked = false
	night_hold = false
	ending_show = null
	_ending_t = 0.0
	_ending_lie.clear()
	if night != null:
		night.clear_votes()
		night.stop_wait()
	GameState.discard_pending_bank()
	if ending_hud != null:
		ending_hud.set_alpha(0.0)
		ending_hud.hide_line()
		ending_hud.hide_carry()
	if crackle_player != null:
		crackle_player.stop()
		crackle_gain.reset()
		crackle_player.volume_db = crackle_gain.db


# ---- The alert ----

## The rows of player `num`'s alert: the hiding choices, then "Keep cooking".
func alert_rows(num: int) -> Array:
	var rows: Array = threat_rows(num).duplicate(true)
	rows.append({"id": "keep", "text": String(threat_cfg["texts"]["keep"]), "ok": true, "reason": ""})
	return rows


## True while player `num`'s alert is up: a sweep is on, the fire can be hidden, they can cook and have not closed it.
func alert_open(num: int) -> bool:
	return threat != null and threat_hiding_open() and stations.has(num) and station_allowed(num) and not bool(_alert_closed.get(num, false))


## The row the pointer of player `num`'s alert is on (a greyed row is never pointed at).
func alert_cursor(num: int) -> int:
	var rows := alert_rows(num)
	var at := int(_alert_cursor.get(num, -1))
	if at < 0 or at >= rows.size() or not bool(rows[at]["ok"]):
		for i in rows.size():
			if bool(rows[i]["ok"]):
				return i
	return at


## One verb of player `num`'s keys or pad while the alert is up: up/left and down/right move the pointer over the rows
## that can be chosen, interact chooses; the rest does nothing. True (the alert took it).
func _alert_input(num: int, verb: String) -> bool:
	var rows := alert_rows(num)
	var picks: Array = []
	for i in rows.size():
		if bool(rows[i]["ok"]):
			picks.append(i)
	var at := alert_cursor(num)
	match verb:
		"up", "left":
			at = int(picks[posmod(picks.find(at) - 1, picks.size())])
		"down", "right":
			at = int(picks[posmod(picks.find(at) + 1, picks.size())])
		"interact":
			_alert_cursor[num] = at
			_alert_pick(num, String(rows[at]["id"]))
			return true
	_alert_cursor[num] = at
	_sync_threat()
	return true


func _on_alert_pressed(num: int, id: String) -> void:
	if alert_open(num):
		_alert_pick(num, id)


func _alert_pick(num: int, id: String) -> void:
	if id == "keep":
		alert_keep(num)
	else:
		threat_choose(id, num)


## "Keep cooking": player `num`'s alert closes. It comes back when the step they are on ends and when the countdown's
## last alert_back_s begin.
func alert_keep(num: int) -> void:
	if not alert_open(num):
		return
	_alert_closed[num] = true
	_alert_watch[num] = _step_sig(num)
	_sync_threat()


func _alert_hint(num: int) -> String:
	var actions: Dictionary = cook_cfg["actions"][str(num)]
	var text := String(threat_cfg["texts"]["hint"]).replace("{interact}", "{%s}" % String(actions["interact"]))
	return InputPrompts.fill(text, InputPrompts.DEVICE_PAD if _pad_of[num] else InputPrompts.DEVICE_KEYBOARD)


## The countdown's words ("" when none shows): spotted, and the whole seconds left.
func countdown_text() -> String:
	if threat == null or threat.phase != Threat.SPOTTED:
		return ""
	return String(threat_cfg["texts"]["countdown"]).replace("{s}", str(ceili(threat.count_left)))


## What the helicopter's screens, the picture and the rotor show now.
func _sync_threat() -> void:
	if threat == null:
		return
	var alerts := {}
	for num in stations:
		if alert_open(num):
			alerts[num] = {"rows": alert_rows(num), "cursor": alert_cursor(num), "title": String(threat_cfg["texts"]["alert_title"]), "hint": _alert_hint(num)}
	var text := countdown_text()
	threat_hud.refresh({"alerts": alerts, "countdown": {"shown": text != "" and not restarting, "text": text}})
	for num in cook_views:
		if cook_views[num].yielded != alerts.has(num):
			cook_views[num].yielded = alerts.has(num)
			cook_views[num].refresh()
	var dt := _threat_dt
	threat_view.apply(threat, _sit_camera_on, covered, _threat_dt)
	_threat_dt = 0.0
	var menus_closed: bool = not pause_menu.is_open and not backpack.is_open
	rotor_on = threat.is_busy() and menus_closed and not restarting
	var sound: Dictionary = threat_cfg["sound"]
	var level := lerpf(float(sound["quiet_db"]), float(sound["loud_db"]), threat.loudness())
	if gun_view != null and punishing and punish_id == "gun":
		level += float(cutscene_cfg()["shows"]["gun"]["duck_db"]) * gun_view.duck_amount()  # (the rotor ducks under the gun)
	if nuke_view != null and punishing and punish_id == "nuke":
		level += nuke_view.rotor_db()  # (K6b-3: it fades with the distance as the helicopter flees, and is gone with it)
		if nuke_view.rotor_gone():
			rotor_on = false
	if punishing and cutscene != null and cutscene.state == Cutscene.FADING:
		rotor_on = false  # (the fade to black takes it down: it is silent when the scene restarts)
	if night_locked():
		rotor_on = false  # (K7: the night is over: the rotor fades out)
	rotor_gain.step(level, rotor_on, dt)  # (K6b-3: the level moves, it never jumps: a jump in a loud loop is a click)
	rotor_player.volume_db = rotor_gain.db
	if rotor_on and not rotor_player.playing and not Music.skips_playback():
		rotor_player.play()
	rotor_player.stream_paused = rotor_gain.silent() and not rotor_on  # (paused or stopped only once it has faded out)
	if not threat.is_busy() and rotor_player.playing and rotor_gain.silent():
		rotor_player.stop()


# ---- Eating (K5a) ----

## The mountain's dizziness settings (the animal scene's own: the data says where they are).
func _dizzy_config() -> Dictionary:
	var node: Variant = Content.mountain(GameState.game_id)
	for key in config["dizzy_from"]:
		node = (node as Dictionary).get(key, {}) if node is Dictionary else {}
	return node as Dictionary


## The travelers who may eat now, in the order the question lists them: the living (a downed traveler is alive and is
## listed), `first` (the one asking, the player's own) first. K5b: with `item_id` a FULL dish that revives (the
## 시로미차) the dead are listed too, after the living ones in that order; no other dish ever offers them. A traveler whose
## return is on show is not listed.
func eaters(first: String, item_id := "") -> Array[String]:
	var out: Array[String] = []
	var order: Array = [first, GameState.partner_of(first)] if GameState.TRAVELERS.has(first) else GameState.TRAVELERS
	var revives: bool = item_id != "" and Eating.revives(_camp_block(), item_id)
	for id in order:
		if _returns.has(String(id)):
			continue
		if GameState.is_dead(String(id)) and not revives:
			continue
		out.append(String(id))
	return out


## How the question names a traveler: their name, and the data's mark after a dead one's.
func who_label(id: String) -> String:
	var label := id.capitalize()
	if GameState.is_dead(id):
		label += " " + String(cook_cfg["eat"]["dead_mark"])
	return label


## The part rows of "Which part?" for `eater` and the full dish `item_id`: {options: [{part, side, label}], blocked:
## [{part, side, label, reason}]}. A paired part reads "손 (left)"; a blocked one says why ("needs 팔").
func part_rows(eater: String, item_id: String) -> Dictionary:
	var found: Dictionary = Eating.options(_camp_block(), GameState, eater, item_id)
	var rows: Array = []
	for entry in found["options"]:
		rows.append({"part": entry["part"], "side": entry["side"], "label": _part_label(String(entry["part"]), String(entry["side"]))})
	var blocked: Array = []
	for entry in found["blocked"]:
		blocked.append({"part": entry["part"], "side": entry["side"], "label": _part_label(String(entry["part"]), String(entry["side"])),
			"reason": String(cook_cfg["eat"]["blocked_reason"]).replace("{needs}", _part_ko(String(entry["blocked_by"]))), "blocked_by": entry["blocked_by"]})
	return {"options": rows, "blocked": blocked}


func _part_label(part: String, side: String) -> String:
	if side == "":
		return _part_ko(part)
	var eat_cfg: Dictionary = cook_cfg["eat"]
	return String(eat_cfg["part_label"]).replace("{part}", _part_ko(part)).replace("{side}", String(eat_cfg["sides"].get(side, side)))


## The station's call (Callable(self, "_host_eat")): the player number is not needed.
func _host_eat(_num_: int, item_id: String, who: String, part := "", side := "") -> Dictionary:
	return eat_dish(item_id, who, part, side)


## `eater` eats the dish item `item_id` from the backpack. Eating.eat decides everything; this shows it: the part that
## grew back pops out on the body, the 막걸리's dizziness starts, a dead traveler's return begins (K5b).
## {ok, text, result}; a refusal keeps the dish. A full 시로미차 for a traveler who lost something says
## {ok: false, ask: "part", who, parts, blocked, text: ""} and keeps it: the question "Which part?" is the UI's; the
## answer is this call again with `part` and `side`.
func eat_dish(item_id: String, eater: String, part := "", side := "") -> Dictionary:
	var nobody := {"ok": false, "text": String(cook_cfg["eat"]["texts"]["nobody"]), "result": {"ok": false, "reason": "dead"}}
	if not travelers.has(eater) or _returns.has(eater):
		return nobody
	var was_dead := GameState.is_dead(eater)
	if was_dead and not Eating.revives(_camp_block(), item_id):  # (the dead take only a full 시로미차)
		return nobody
	var cause := String(GameState.carried_of(eater)["death_cause"])
	var was_downed := GameState.is_downed(eater)
	var rules := {"refuse_unneeded": true}
	var res: Dictionary = Eating.eat(_camp_block(), GameState, eater, item_id, GameState.inventory, part, side, rules)
	if not bool(res["ok"]) and String(res["reason"]) == "choice_needed":
		var rows := part_rows(eater, item_id)
		return {"ok": false, "text": "", "ask": "part", "who": eater, "parts": rows["options"], "blocked": rows["blocked"], "result": res}
	var text := _eat_text(res, eater, was_downed, was_dead)
	if bool(res["ok"]):
		if was_dead and bool(res["revived"]):
			_begin_return(eater, cause)
		elif res["restored"] != null:
			_regrow(eater, String(res["restored"]["part"]), String(res["restored"]["side"]))
		if String(res["effect"]) == "dizzy":
			dizzy.start(eater)
	_refresh_texts()
	return {"ok": bool(res["ok"]), "text": text, "result": res}


## The sentence for an eat() result: what grew back, or what could not and why, or that it only filled the
## stomach; then who got up and who is dizzy. Part names are the data's Korean words. A traveler who came back
## from the dead: "<name> is back.".
func _eat_text(res: Dictionary, eater: String, was_downed: bool, was_dead := false) -> String:
	var texts: Dictionary = cook_cfg["eat"]["texts"]
	var who := eater.capitalize()
	if not bool(res["ok"]):
		if String(res["reason"]) == "not_needed":
			return String(texts["not_needed"]).replace("{who}", who)
		return String(texts["nobody"])
	if was_dead and bool(res["revived"]):
		return String(texts["back"]).replace("{who}", who)
	var lines: Array[String] = []
	if res["restored"] != null:
		lines.append(String(texts["grew"]).replace("{part}", _part_ko(String(res["restored"]["part"]))))
	elif bool(res["full"]) and not (res["blocked"] as Array).is_empty():
		var wait: Dictionary = res["blocked"][0]
		lines.append(String(texts["blocked"]).replace("{part}", _part_ko(String(wait["part"]))).replace("{needs}", _part_ko(String(wait["blocked_by"]))))
	else:
		lines.append(String(texts["filled"]))
	if was_downed and not GameState.is_downed(eater):
		lines.append(String(texts["got_up"]).replace("{who}", who))
	if String(res["effect"]) == "dizzy":
		lines.append(String(texts["dizzy"]).replace("{who}", who))
	return " ".join(lines)


## The Korean word of a body part, from the disaster data.
func _part_ko(part: String) -> String:
	for word in _disaster["words"]:
		if String(word["part"]) == part:
			return String(word["ko"])
	return part


## The backpack's place key on a dish row (or a click): `who` "" starts it: {result: "ask", who: [ids], labels} when more
## than one may eat, else it eats at once; with a `who` that one eats. With `part` (and `side`) the part chosen for
## `who` is eaten for. {result: "ate" | "refused" | "ask" | "ask_part" | "", who, text}; "ask_part" also has eater,
## parts, blocked (the question "Which part?").
func eat_from_backpack(item_id: String, who := "", part := "", side := "") -> Dictionary:
	var none := {"result": "", "who": [], "text": ""}
	if backpack_user == "" or restarting or punishing or night_locked() or (phase != WALK and phase != SITTING):
		return none
	if CampData.recipe_of_item(_camp_block(), item_id) == "" or GameState.inventory.count(item_id) < 1:
		return none
	var list := eaters(backpack_user, item_id)
	if who == "":
		if list.is_empty():
			return {"result": "refused", "who": [], "text": String(cook_cfg["eat"]["texts"]["nobody"])}
		if list.size() > 1:
			var labels := {}
			for id in list:
				labels[id] = who_label(id)
			return {"result": "ask", "who": list, "labels": labels, "text": ""}
		who = list[0]
	elif not list.has(who):
		return {"result": "refused", "who": [], "text": String(cook_cfg["eat"]["texts"]["nobody"])}
	var done := eat_dish(item_id, who, part, side)
	if String(done.get("ask", "")) == "part":
		return {"result": "ask_part", "who": [], "eater": who, "parts": done["parts"], "blocked": done["blocked"], "text": ""}
	return {"result": "ate" if bool(done["ok"]) else "refused", "who": [], "text": String(done["text"])}


## A lost part of `id` grows back on the body: it pops out of its stump over eat.grow_s with a last spurt of blood;
## the bleeding at that cut stops at once and the cuts are worked out again when it has grown (a returned arm
## still lacks its hand: that cut bleeds at the wrist). The body state follows GameState.
func _regrow(id: String, part: String, side: String) -> void:
	var eat_cfg: Dictionary = cook_cfg["eat"]
	var names: Array = views[id].restore_part(part, side, float(eat_cfg["grow_s"]), eat_cfg["spurt"])
	_remove_drips(id, names)
	(bodies[id] as BodyState).import_state(GameState.carried_of(id)["lost"])
	_cuts_due[id] = float(eat_cfg["grow_s"])


## K5b: a dead traveler drank the tea (GameState is final already: alive with the tea's hearts, the fatal part back).
## The show: they twitch where they lie, the part that killed them grows back with a big spurt (a death by bleeding out
## only gasps), they stand up, and when it is over they may act and (at a lit fire) walk to their seat. The other
## player goes on meanwhile; the pool stays. `cause` is what killed them.
func _begin_return(id: String, cause: String) -> void:
	var cfg: Dictionary = config["revive"]
	(bodies[id] as BodyState).import_state(GameState.carried_of(id)["lost"])
	_returns[id] = {"t": 0.0, "stage": "twitch", "cause": cause, "yaw": travelers[id].rotation.y}
	views[id].twitch(float(cfg["twitch_s"]), float(cfg["twitch_deg"]), float(cfg["twitch_hz"]))


func _tick_returns(delta: float) -> void:
	if _returns.is_empty():
		return
	var cfg: Dictionary = config["revive"]
	for id in _returns.keys():
		var rec: Dictionary = _returns[id]
		rec["t"] = float(rec["t"]) + delta
		var grow_at := float(cfg["twitch_s"])
		var rise_at := grow_at + (float(cfg["gasp_s"]) if String(rec["cause"]) == "bleed_out" else float(cfg["grow_s"]))
		var end_at := rise_at + float(cfg["rise_s"]) + float(cfg["pause_s"])
		if String(rec["stage"]) == "twitch" and float(rec["t"]) >= grow_at:
			rec["stage"] = "grow"
			_return_grow(String(id), rec)
		if String(rec["stage"]) == "grow" and float(rec["t"]) >= rise_at:
			rec["stage"] = "rise"
			_return_rise(String(id))
		if String(rec["stage"]) == "rise":
			var u := clampf((float(rec["t"]) - rise_at) / maxf(float(cfg["rise_s"]), 0.001), 0.0, 1.0)
			travelers[id].rotation.y = lerp_angle(float(rec["yaw"]), PI, smoothstep(0.0, 1.0, u))
			if float(rec["t"]) >= end_at:
				_finish_return(String(id))


## The part that killed them grows back: every piece the death hid that nothing else they lost keeps hidden, the first
## of the death's own parts with the big spurt. A death by bleeding out has none: the body only gasps.
func _return_grow(id: String, rec: Dictionary) -> void:
	var cfg: Dictionary = config["revive"]
	var view = views[id]
	var cause := String(rec["cause"])
	if cause == "bleed_out":
		view.gasp(float(cfg["gasp_s"]), float(cfg["gasp_scale"]))
		return
	var lost_now: Dictionary = GameState.carried_of(id)["lost"]
	var parts: Array = (config["corpse"]["missing"].get(cause, []) as Array).duplicate()
	var spurt_part: String = String(parts[0]) if not parts.is_empty() else cause
	if not parts.has(cause):
		parts.append(cause)
	var part_pieces: Dictionary = _body_cfg["part_pieces"]
	for part in parts:
		var sides: Array = ["left", "right"] if part_pieces.get(part) is Dictionary else [""]
		for side in sides:
			if (lost_now.get(part, []) as Array).has(side):
				continue  # (still lost: it stays gone and bleeds)
			var hidden := false
			for piece in view.pieces_for(String(part), String(side)):
				hidden = hidden or not view.piece_visible(piece)
			if not hidden:
				continue
			view.restore_part(String(part), String(side), float(cfg["grow_s"]), cfg["spurt"] if String(part) == spurt_part else {})


## They get up: the ground holds them again, the cuts they still have bleed again.
func _return_rise(id: String) -> void:
	var cfg: Dictionary = config["revive"]
	if _dead_layers.has(id):
		travelers[id].collision_layer = int(_dead_layers[id])
		_dead_layers.erase(id)
	views[id].get_up(float(cfg["rise_s"]))
	_cuts_due.erase(id)
	_refresh_cuts(id)


## The show is over: they act as anyone does. A lit fire sends them to their seat (the late seaters walk); a fire
## that is out or not lit yet leaves them standing, ready to walk.
func _finish_return(id: String) -> void:
	_returns.erase(id)
	if is_coop() and p_ids.has(id) and not stations.has(player_of(id)):
		_make_station(player_of(id))
	_sync_cook()
	traveler_returned.emit(id)


func _tick_cuts(delta: float) -> void:
	for id in _cuts_due.keys():
		_cuts_due[id] = float(_cuts_due[id]) - delta
		if float(_cuts_due[id]) <= 0.0:
			_cuts_due.erase(id)
			_refresh_cuts(String(id))


## The sideways drift of every dizzy traveler's walking (where they face is where the walk goes).
func _apply_dizzy() -> void:
	for id in travelers:
		var body: CharacterBody3D = travelers[id]
		var facing := Vector2(-sin(body.rotation.y), -cos(body.rotation.y))
		body.drift = dizzy.drift(facing) if dizzy.is_dizzy(id) and phase == WALK else Vector2.ZERO


## A light sway of the sitting camera while someone seated is dizzy (none otherwise: the offsets are 0).
func _apply_sway() -> void:
	var sway := Vector2.ZERO
	if gun_view != null and punishing and punish_id == "gun":
		sway = gun_view.shake_offset()  # (K6b-2: the rounds shake the picture a little)
	if _sit_camera_on:
		for id in seated:
			if dizzy.is_dizzy(String(id)):
				sway = dizzy.sway()
				break
	camera.h_offset = sway.x
	camera.v_offset = sway.y


# ---- Feeding the fire (K3b) ----

## True if player `num` may feed the burning fire now: seated at it and able to act.
func feed_allowed(num := 0) -> bool:
	return phase == SITTING and is_lit and burn.is_burning() and not restarting and not punishing and not night_locked() and can_act(actor_of(num))


## The "Feed the fire" row of player `num`'s list: {show, ok, reason}.
func feed_info(num := 0) -> Dictionary:
	if not feed_allowed(num):
		return {"show": false, "ok": false, "reason": ""}
	var texts: Dictionary = cook_cfg["feed"]
	if fuel.feed_action(GameState.inventory, GameState.tools, _num(num)) == "":
		return {"show": true, "ok": false, "reason": String(texts["none"])}
	if not burn.can_feed():
		return {"show": true, "ok": false, "reason": String(texts["full"])}
	return {"show": true, "ok": true, "reason": ""}


## Player `num` feeds the fire: a loose fuel item goes on; with none, an equipped wooden tool is asked
## about first ("ask") and burned by the second press. {result: "fed" | "ask" | "full" | "none" | "", text}.
## At the cap nothing is taken ("full"). While the fire is not burning (or the player is not seated) "".
func feed_fire(num := 0) -> Dictionary:
	if not feed_allowed(num):
		return {"result": "", "text": ""}
	var texts: Dictionary = cook_cfg["feed"]
	if fuel.feed_action(GameState.inventory, GameState.tools, _num(num)) == "":
		return {"result": "none", "text": String(texts["none"])}
	if not burn.can_feed():
		return {"result": "full", "text": String(texts["full"])}
	var done: Dictionary = fuel.press_feed(GameState.inventory, GameState.tools, _num(num))
	if String(done.get("action", "")) == Fuel.BURN_ASK:
		return {"result": "ask", "text": String(config["fuel"]["prompts"]["burn_confirm"]).replace("{tool}", GroundItems.name_of(String(done["tool"])))}
	return _fed(done, actor_of(num))


## The backpack's place key on a fuel row: that item goes on the fire. {ok, text} (the HUD shows the text).
func feed_from_backpack(item_id: String) -> Dictionary:
	if backpack_user == "" or not feed_allowed(player_of(backpack_user) if is_coop() else 0) or phase != SITTING:
		return {"ok": false, "text": ""}
	var texts: Dictionary = cook_cfg["feed"]
	var num := _num(player_of(backpack_user) if is_coop() else 1)
	if not burn.can_feed():
		return {"ok": false, "text": String(texts["full"])}
	if GameState.inventory.count(item_id) < 1:
		return {"ok": false, "text": String(texts["none"])}
	_fed(fuel.press_feed(GameState.inventory, GameState.tools, num, item_id), backpack_user)
	return {"ok": true, "text": String(texts["fed"])}


## What was put on the fire is counted: burning time, a floating "-1 name", the meter and the flames.
func _fed(done: Dictionary, id: String) -> Dictionary:
	burn.feed()
	var what := String(done["item"]) if done.has("item") else String(done["tool"])
	if done.has("tool"):
		backpack_hud.set_tools(GameState.tools)
	FloatLabel.make(self, "-1 %s" % GroundItems.name_of(what), travelers[id].global_position + Vector3(0.0, float(config["float_lift_m"]), 0.0), _float_config)
	_sync_fire()
	_refresh_texts()
	return {"result": "fed", "text": String(cook_cfg["feed"]["fed"])}


# ---- Fuel, the note, the ring and the fire (K2b) ----

## The player number a Fuel call knows (solo's one player is 1).
func _num(num: int) -> int:
	return maxi(num, 1)


func _near_ring(id: String) -> bool:
	return _flat_of(travelers[id]).distance_to(fire_at) <= float(config["fuel"]["ring_reach_m"])


## What the interact key would do at the ring for player `num` now: "add" (put a fuel item on), "burn_ask"
## (ask about burning the equipped wooden tool), "burn" (the question is up: burn it), "light", or ""
## (nothing: not at the ring, lit already, or something is missing: ring_missing() says what).
func ring_action(num := 0) -> String:
	if is_lit or not picks_allowed(num):
		return ""
	var id := actor_of(num)
	if _carries(id) or not _near_ring(id):
		return ""
	return fuel.action_for(GameState.inventory, GameState.tools, pot.is_placed(), _num(num))


## What the fire still needs, as the prompt says it ("" if nothing).
func ring_missing() -> String:
	var prompts: Dictionary = config["fuel"]["prompts"]
	var needs: Dictionary = fuel.missing(pot.is_placed())
	var list: Array[String] = []
	if needs["pot"]:
		list.append(String(prompts["missing_pot"]))
	if int(needs["fuel"]) > 0:
		list.append(String(prompts["missing_fuel"]).replace("{n}", str(needs["fuel"])))
	return "" if list.is_empty() else String(prompts["missing"]).replace("{list}", ", ".join(list))


## Lights the fire for player `num` if the ring is ready (the pot on it, all the fuel in) and they stand
## at it. False (nothing happens) if something is missing.
func light_fire(num := 0) -> bool:
	if ring_action(num) != Fuel.LIGHT:
		return false
	return _ring_interact(actor_of(num), num)


func _ring_interact(id: String, num: int) -> bool:
	if ring_action(num) == "":
		return false
	var result: Dictionary = fuel.press(GameState.inventory, GameState.tools, pot.is_placed(), _num(num))
	if result.is_empty():
		return false
	var lift := Vector3(0.0, float(config["float_lift_m"]), 0.0)
	match String(result["action"]):
		Fuel.ADD:
			var item := String(result["item"])
			fire_view.add_stick(_fuel_color(item))
			fire_view.set_counter(fuel.count, fuel.needed)
			FloatLabel.make(self, "-1 %s" % GroundItems.name_of(item), travelers[id].global_position + lift, _float_config)
		Fuel.BURN:
			var tool_id := String(result["tool"])
			fire_view.add_stick(_fuel_color(String(config["fuel"]["items"][0])))
			fire_view.set_counter(fuel.count, fuel.needed)
			FloatLabel.make(self, "-1 %s" % GroundItems.name_of(tool_id), travelers[id].global_position + lift, _float_config)
			backpack_hud.set_tools(GameState.tools)
		Fuel.LIGHT:
			fuel.clear_question()
			_ignite(false)
	_refresh_texts()
	return true


func _fuel_color(item_id: String) -> Color:
	return _color(config["fuel"]["colors"].get(item_id, config["fuel"]["colors"][config["fuel"]["items"][0]]))


## What the interact key says near the ring, the fuel or the note ("" if nothing; the pot's own
## prompts come first, in prompt_text()).
func _site_prompt(num: int) -> String:
	if not picks_allowed(num):
		return ""
	var id := actor_of(num)
	var prompts: Dictionary = config["fuel"]["prompts"]
	if not is_lit and _near_ring(id):
		match ring_action(num):
			Fuel.ADD:
				return String(prompts["add"]).replace("{item}", GroundItems.name_of(Fuel.held_fuel(GameState.inventory)))
			Fuel.BURN_ASK:
				return String(prompts["burn_ask"]).replace("{tool}", GroundItems.name_of(String(fuel.burnable_tool(GameState.tools)["id"])))
			Fuel.BURN:
				return String(prompts["burn_confirm"]).replace("{tool}", GroundItems.name_of(String(fuel.burnable_tool(GameState.tools)["id"])))
			Fuel.LIGHT:
				return String(prompts["light"])
		return ring_missing()
	var found := _nearest_pickup(id)
	if found.is_empty():
		return ""
	if found["kind"] == "note" or found["kind"] == "recipe_note":
		return String(config["note"]["prompt"])
	return String(prompts["take"]).replace("{item}", GroundItems.name_of(String(fuel_pickups[int(found["index"])]["id"])))


## The nearest fuel pickup or the note within reach of traveler `id`: {"kind": "fuel", "index"} or {"kind": "note"}, {} if none.
func _nearest_pickup(id: String) -> Dictionary:
	var me := _flat_of(travelers[id])
	var best := {}
	var best_distance := INF
	for i in fuel_pickups.size():
		var distance := me.distance_to(fuel_pickups[i]["at"])
		if distance <= float(config["fuel"]["reach_m"]) and distance < best_distance:
			best = {"kind": "fuel", "index": i}
			best_distance = distance
	for i in recipe_note_pickups.size():
		var distance := me.distance_to(recipe_note_pickups[i]["at"])
		if distance <= float(config["note"]["reach_m"]) and distance < best_distance:
			best = {"kind": "recipe_note", "index": i}
			best_distance = distance
	if note_node != null and me.distance_to(note_at) <= float(config["note"]["reach_m"]) and me.distance_to(note_at) < best_distance:
		best = {"kind": "note"}
	return best


func _take_pickup(id: String) -> bool:
	var found := _nearest_pickup(id)
	if found.is_empty():
		return false
	var lift := Vector3(0.0, float(config["float_lift_m"]) - 1.0, 0.0)
	if found["kind"] == "note":
		var at := note_node.global_position
		_take_note()
		FloatLabel.make(self, String(config["note"]["pickup_text"]), at + lift, _float_config)
		return true
	if found["kind"] == "recipe_note":
		var taken: Dictionary = recipe_note_pickups[int(found["index"])]
		recipe_note_pickups.remove_at(int(found["index"]))
		GameState.inventory.add(String(taken["id"]))
		FloatLabel.make(self, String(config["note"]["pickup_text"]), (taken["node"] as Node3D).global_position + lift, _float_config)
		var gift: Dictionary = _camp_block().get("note_gifts", {}).get(String(taken["id"]), {})  # (K5b: this note also gives an item)
		if not gift.is_empty():
			GameState.inventory.add(String(gift["item"]), int(gift["count"]))
			FloatLabel.make(self, "+%d %s" % [int(gift["count"]), GroundItems.name_of(String(gift["item"]))], (taken["node"] as Node3D).global_position + lift + Vector3(0.0, 0.5, 0.0), _float_config)
		(taken["node"] as Node3D).queue_free()
		return true
	var entry: Dictionary = fuel_pickups[int(found["index"])]
	fuel_pickups.remove_at(int(found["index"]))
	GameState.inventory.add(String(entry["id"]))
	FloatLabel.make(self, "+1 %s" % GroundItems.name_of(String(entry["id"])), (entry["node"] as Node3D).global_position + lift, _float_config)
	(entry["node"] as Node3D).queue_free()
	return true


## The note goes into the notebook and leaves the ground.
func _take_note() -> void:
	note_taken = true
	GameState.inventory.add(String(config["note"]["item"]))
	if note_node != null:
		note_node.queue_free()
		note_node = null


## The pot's glint: a sparkle on the handle for show_s every every_s while the pot lies on the ground.
func _tick_glint(delta: float) -> void:
	if glint == null:
		return
	_glint_t += delta
	var cfg: Dictionary = config["pot"]["handle"]["glint"]
	var into := fmod(_glint_t, float(cfg["every_s"]))
	var strength := sin(PI * into / float(cfg["show_s"])) if into < float(cfg["show_s"]) else 0.0
	glint.scale = Vector3.ONE * maxf(strength, 0.001)
	glint.visible = strength > 0.02 and [Pot.HIDDEN, Pot.LIFTED, Pot.DOWN].has(pot.phase)


## True while the controls are locked: from lighting until the camera is down.
func controls_locked() -> bool:
	return phase == SEATING or phase == DROPPING


## The clock of the sky, 0 (dusk) to 1 (full night); 0 until the fire is lit.
func sky_value() -> float:
	return sky_clock.value()


func _ignite(instant: bool) -> void:
	if is_lit:
		return
	var relit := lit_once
	is_lit = true
	lit_once = true
	if not relit and threat != null:
		threat.start()  # (the first pass comes an interval after the first lighting)
	if sky_view == null:
		_build_sky_view()
	fire_view.ignite()
	_sync_pot()
	burn.light(fuel.count)
	_sync_fire()
	sky_clock.start()
	_apply_sky()
	var lines: Array[String] = []
	var line_s := 0.0
	if not note_taken:
		_take_note()
		var line: Dictionary = config["note"]["auto_line"]
		lines.append(String(line["text"]))
		line_s = float(line["show_s"])
	if not relit and not config.has("visitor") and hand_over_scrap(false):  # (a mountain with no visitor: the first lighting hands the scrap over)
		lines.append(String(config["recipe_notes"]["scrap_line"]["text"]))
		line_s = maxf(line_s, float(config["recipe_notes"]["scrap_line"]["show_s"]))
	if not relit and visitor != null:  # (the first lighting only: she comes once per run)
		visitor.start(float(config["visitor"]["debug_wait_s"]) if debug_visitor_mode() != "" else -1.0)
	if not lines.is_empty():
		_show_line("\n".join(lines), line_s)
	sitters.clear()
	seated.clear()
	for id in GameState.TRAVELERS:
		if can_act(id):
			sitters.append(id)
	if get_node_or_null("Seat_" + String(GameState.TRAVELERS[0])) == null:
		_build_seat_logs()
	phase = SEATING
	_seat_t = 0.0
	_settle_left = float(config["sit"]["settle_s"])
	if relit:
		fire_relit.emit()
	else:
		fire_lit.emit()
	if instant:
		for id in sitters:
			_snap_to_seat(id)
			views[id].advance(float(config["sit"]["sit_s"]) + 0.1)
		_enter_sit_camera()
		fade_rect.color.a = 0.0
		phase = SITTING
	_refresh_texts()


func _tick_lit(delta: float) -> void:
	match phase:
		SEATING:
			_tick_seating(delta)
		DROPPING:
			_tick_dropping(delta)
	_tick_late_seaters(delta)


## K5b: a traveler who can act again after the sitting began (fed when downed, or back from the dead) walks to their
## seat and sits, the way the others did (set on the seat after walk_timeout_s).
func _tick_late_seaters(delta: float) -> void:
	var cfg: Dictionary = config["sit"]
	for id in GameState.TRAVELERS:
		if seated.has(id) or sitters.has(id) or not can_act(id):
			_late_t.erase(id)
			continue
		_late_t[id] = float(_late_t.get(id, 0.0)) + delta
		var spot: Vector2 = seats[id]
		if _flat_of(travelers[id]).distance_to(spot) <= float(cfg["arrive_m"]) or float(_late_t[id]) >= float(cfg["walk_timeout_s"]):
			_late_t.erase(id)
			sitters.append(id)
			_snap_to_seat(id)
		else:
			travelers[id].follow(Vector3(spot.x, 0.0, spot.y), 0.0, delta)


## The living walk to their seats (set on them after walk_timeout_s), sit, and settle_s later the camera drops.
func _tick_seating(delta: float) -> void:
	_seat_t += delta
	var cfg: Dictionary = config["sit"]
	var all_there := true
	for id in sitters:
		if seated.has(id):
			continue
		var spot: Vector2 = seats[id]
		if _flat_of(travelers[id]).distance_to(spot) <= float(cfg["arrive_m"]) or _seat_t >= float(cfg["walk_timeout_s"]):
			_snap_to_seat(id)
		else:
			travelers[id].follow(Vector3(spot.x, 0.0, spot.y), 0.0, delta)
			all_there = false
	if not all_there:
		return
	for id in sitters:
		if not views[id].is_seated():
			return
	_settle_left -= delta
	if _settle_left <= 0.0:
		phase = DROPPING
		_drop_stage = "dive"
		_drop_t = 0.0
		_drop_from = {"pitch": float(config["camera"]["pitch_deg"]), "size": camera.size, "aim": group_camera.aim}


## `id` sits on their seat, facing the fire, as a body that sank onto a log.
func _snap_to_seat(id: String) -> void:
	var spot: Vector2 = seats[id]
	var traveler: Node3D = travelers[id]
	traveler.global_position = Vector3(spot.x, 0.0, spot.y)
	var toward := fire_at - spot
	traveler.rotation.y = atan2(-toward.x, -toward.y)
	if not _seat_layers.has(id):
		_seat_layers[id] = traveler.collision_layer
	traveler.collision_layer = 0
	views[id].sit(float(config["sit"]["sit_s"]))
	seated[id] = true


func _tick_dropping(delta: float) -> void:
	var cfg: Dictionary = config["sit"]["drop"]
	_drop_t += delta
	match _drop_stage:
		"dive":  # the top-down camera tips and tightens round the fire
			var u := clampf(_drop_t / float(cfg["seconds"]), 0.0, 1.0)
			var e := smoothstep(0.0, 1.0, u)
			var pitch := lerpf(float(_drop_from["pitch"]), float(cfg["end_pitch_deg"]), e)
			var aim: Vector2 = (_drop_from["aim"] as Vector2).lerp(fire_at, e)
			camera.size = lerpf(float(_drop_from["size"]), float(cfg["end_size"]), e)
			camera.rotation_degrees = Vector3(-pitch, 0.0, 0.0)
			var distance := float(config["camera"]["distance"])
			camera.global_position = Vector3(aim.x, distance * sin(deg_to_rad(pitch)), aim.y + distance * cos(deg_to_rad(pitch)))
			if u >= 1.0:
				_drop_stage = "fade_out"
				_drop_t = 0.0
		"fade_out":  # to black; the projection changes where nobody sees it
			fade_rect.color.a = clampf(_drop_t / float(cfg["fade_out_s"]), 0.0, 1.0)
			if _drop_t >= float(cfg["fade_out_s"]):
				_enter_sit_camera()
				_drop_stage = "fade_in"
				_drop_t = 0.0
		"fade_in":
			fade_rect.color.a = 1.0 - clampf(_drop_t / float(cfg["fade_in_s"]), 0.0, 1.0)
			if _drop_t >= float(cfg["fade_in_s"]):
				fade_rect.color.a = 0.0
				_drop_stage = ""
				phase = SITTING


## The sitting camera: perspective, low by the fire, looking along the ground toward the mountain; the
## sky shows behind it, and the trees whose tops would cut into the upper part of the picture go.
func _enter_sit_camera() -> void:
	var cfg: Dictionary = config["sit"]["camera"]
	_sit_camera_on = true
	var base := Vector3(fire_at.x, 0.0, fire_at.y)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = float(cfg["fov"])
	camera.far = float(cfg["far"])
	camera.look_at_from_position(base + _vec3(cfg["position"]), base + _vec3(cfg["look_at"]), Vector3.UP)
	var env: Environment = $WorldEnvironment.environment
	var sky := Sky.new()
	_sky_material = ProceduralSkyMaterial.new()
	sky.sky_material = _sky_material
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sky_view.set_shown(true)
	_hide_high_trees()
	_apply_sky()


## The camera back up to the walking view: orthographic, pitched down, following the travelers; the
## sky is the plain backdrop again (its colours still follow the sky clock) and every tree shows.
func _leave_sit_camera() -> void:
	var env: Environment = $WorldEnvironment.environment
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.far = _walk_far
	camera.rotation_degrees = Vector3(-float(config["camera"]["pitch_deg"]), 0.0, 0.0)
	env.background_mode = Environment.BG_COLOR
	env.sky = null
	_sky_material = null
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	if sky_view != null:
		sky_view.set_shown(false)
	for tree in scenery_trees:
		tree.visible = true
	_sit_camera_on = false
	update_camera(0.0, true)
	_apply_sky()


## Puts the fire out (the burning time ran out; the helicopter step calls it with its own reason): the
## flames go and the ash glows, the cooking freezes where it stands and its panels close, the travelers
## stand up, the camera rises to the walking view and the ring wants relight_fuel fuel to light it
## again. The sky clock keeps running. False if the fire was not lit.
func put_out(reason := "") -> bool:
	if not is_lit:
		return false
	is_lit = false
	burn.extinguish()
	fire_view.extinguish()
	fuel.reset_ring(int(config["burn"]["relight_fuel"]))
	fire_view.set_counter(0, fuel.needed)
	for id in seated:
		_stand(id)
	sitters.clear()
	seated.clear()
	_late_t.clear()
	_drop_stage = ""
	fade_rect.color.a = 0.0
	phase = WALK
	_leave_sit_camera()
	_sync_pot()
	_ensure_fuel()
	var line: Dictionary = config["burn"]
	_show_line(String(line["out_text"]), float(line["out_show_s"]))
	_sync_cook()
	_refresh_texts()
	fire_out.emit(reason)
	return true


## True while the fire is out after having burned (the ring wants fuel to light it again).
func fire_is_out() -> bool:
	return lit_once and not is_lit


func _stand(id: String) -> void:
	views[id].stand()
	if _seat_layers.has(id):
		travelers[id].collision_layer = int(_seat_layers[id])
		_seat_layers.erase(id)


func _on_burn_warned() -> void:
	_show_line(String(config["burn"]["warn_text"]), float(config["burn"]["warn_show_s"]))


## The flames and light follow the burning time left; the meter shows it.
func _sync_fire() -> void:
	if fire_view == null or burn == null:
		return
	var below := maxf(float(config["burn"]["shrink_below_s"]), 0.001)
	if not night_locked():  # (K7: the ending sinks the flames itself)
		fire_view.set_strength(clampf(burn.left / below, 0.0, 1.0) if burn.is_burning() else 1.0)
	if fire_meter != null:
		fire_meter.show_fire(is_lit and phase == SITTING and burn.is_burning() and not punishing and not night_locked(), burn.left, burn.max_s(), burn.left <= burn.warn_s, burn.clock_text())


## Hides every tree whose top would show above the sky line (sit.sky_share_min of the picture, from the top).
func _hide_high_trees() -> void:
	var size := get_viewport().get_visible_rect().size
	var limit := size.y * float(config["sit"]["sky_share_min"])
	for tree in scenery_trees:
		var top := _tree_top(tree)
		if not camera.is_position_behind(top) and camera.unproject_position(top).y < limit:
			tree.visible = false


func _tree_top(tree: Node3D) -> Vector3:
	return tree.global_position + Vector3(0.0, float(config["trees"]["trunk_height_m"]) + float(config["trees"]["crown_height_m"]) - 0.3, 0.0)


## The share of the picture's height, from its top, that shows only sky: above the ground's far edge and
## above every tree still shown. 1 = all sky. Meaningful once the sitting camera is up.
func sky_share() -> float:
	var size := get_viewport().get_visible_rect().size
	var top := size.y
	var far_edge := Vector3(fire_at.x, 0.0, ground_rect.position.y)
	if not camera.is_position_behind(far_edge):
		top = minf(top, camera.unproject_position(far_edge).y)
	for tree in scenery_trees:
		if tree.visible and not camera.is_position_behind(_tree_top(tree)):
			top = minf(top, camera.unproject_position(_tree_top(tree)).y)
	return top / size.y


## What the sky clock says, on the light, the sky and the sky art.
func _apply_sky() -> void:
	if not sky_clock.running:
		return
	var state: Dictionary = sky_clock.state()
	var env: Environment = $WorldEnvironment.environment
	env.background_color = state["top"]
	env.ambient_light_color = state["ambient"]
	env.ambient_light_energy = float(state["ambient_energy"])
	_sun.light_energy = float(state["sun_energy"])
	if _sky_material != null:
		_sky_material.sky_top_color = state["top"]
		_sky_material.sky_horizon_color = state["horizon"]
		_sky_material.ground_horizon_color = state["horizon"]
		_sky_material.ground_bottom_color = state["ground"]
	sky_view.apply(state)


func _build_sky_view() -> void:
	sky_view = SkyView.new()
	add_child(sky_view)
	sky_view.setup(config["sky"], Vector3(fire_at.x, 0.0, fire_at.y))


func _build_seat_logs() -> void:
	var cfg: Dictionary = config["sit"]["log"]
	var size: Array = cfg["size_m"]
	var box := BoxMesh.new()
	box.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
	for id in GameState.TRAVELERS:
		var seat := Traveler.gray_mesh(box, _color(cfg["color"]))
		seat.name = "Seat_" + id
		add_child(seat)
		var spot: Vector2 = seats[id]
		seat.global_position = Vector3(spot.x, float(size[1]) / 2.0, spot.y)
		var toward := fire_at - spot  # (the log lies across the way they face)
		seat.rotation.y = atan2(-toward.x, -toward.y)


## --debug-lit: the pot on the fire, the fuel in, the fire lit, everyone seated and the camera down.
func _start_debug_lit() -> void:
	pot.phase = Pot.PLACED
	pot.at = pot.fire
	pot.carrier = ""
	fuel.count = fuel.needed
	for i in fuel.needed:
		fire_view.add_stick(_fuel_color(String(config["fuel"]["items"][0])))
	fire_view.set_counter(fuel.count, fuel.needed)
	_ignite(true)


func _build_fade() -> void:
	fade_layer = CanvasLayer.new()
	fade_layer.name = "Fade"
	fade_layer.layer = 50
	add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(fade_rect)


func fade_alpha() -> float:
	return fade_rect.color.a


static func _vec3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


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
	return phase == WALK and not restarting and not punishing and not night_locked() and not pause_menu.is_open and not backpack.is_open and can_act(actor_of(num))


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
	_skip_hold.clear()
	_cut_held.clear()  # (a key let go while the menu is open is not seen: it must be pressed again)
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
	return (phase == WALK or phase == SITTING) and can_act(actor_of(num)) and not pause_menu.is_open and pause_menu.restart_requests == 0 and not restarting and not punishing and not night_locked()


func _pause_for_panel() -> void:
	_skip_hold.clear()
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
	_night_clear()  # (K7: an ending on its way ends; what it banked is thrown away)
	_visitor_clear()  # (she and everything she gave go: the backpack is the scene start's again)
	_cutscene_clear()  # (K6b-1: a punishment on show ends)
	_threat_clear()  # (K6a: the helicopter, the cover and the alerts go)
	_returns.clear()  # (K5b: a return on show ends; the dead are dead again, as on arrival)
	GameState.restart_scene()
	for num in stations:
		stations[num].reset()
	dizzy.left.clear()
	pool.clear()
	burn.reset()
	_sync_cook()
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
	_sun = sun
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
			_dead_layers[id] = traveler.collision_layer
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
	for part in lost:
		for side in lost[part]:
			view.remove_part(String(part), String(side))
	_add_cuts(id, view, lost, not GameState.is_dead(id))
	if GameState.is_dead(id):
		var missing: Array = config["corpse"]["missing"].get(String(carried["death_cause"]), [])
		for i in missing.size():
			for piece in view.remove_part(String(missing[i]), ""):
				if i == 0:
					view.add_stump(piece)
		view.fall()  # on the ground, not sitting
		view.advance(view.fall_seconds() + 0.1)  # lying already
		_add_pool(id)


## A stump on every piece of each cut (a lost part that did not go with a bigger one), and, for a traveler who
## lives, a drip at the first piece of each: every cut bleeds, where it is, in whatever pose the body has.
func _add_cuts(id: String, view: Node3D, lost: Dictionary, bleeding: bool) -> void:
	for part in lost:
		for side in lost[part]:
			if _nested_in_lost(String(part), String(side), lost):
				continue
			var first := true
			for piece in view.pieces_for(String(part), String(side)):
				view.add_stump(piece)
				if bleeding and first:
					_add_drip(id, view, piece)
					first = false


## Every stump and drip of `id` goes, and is made again from what the body lacks now.
func _refresh_cuts(id: String) -> void:
	var view = views[id]
	for cap in view.stumps.duplicate():
		if cap.has_meta("piece"):
			view.remove_stump(String(cap.get_meta("piece")))
	_remove_drips(id, [])
	_add_cuts(id, view, (bodies[id] as BodyState).export_state(), not GameState.is_dead(id))


## Takes the drips at the cuts of `pieces` away ([] = all of them). `drips[id]` is the first that is left.
func _remove_drips(id: String, pieces: Array) -> void:
	var left: Array = []
	for entry in cut_drips.get(id, []):
		if pieces.is_empty() or pieces.has(entry["piece"]):
			views[id].unfollow(entry["node"])
			(entry["node"] as Node).queue_free()
		else:
			left.append(entry)
	if left.is_empty():
		cut_drips.erase(id)
		drips.erase(id)
	else:
		cut_drips[id] = left
		drips[id] = left[0]["node"]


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
	drops.emitting = true
	view.root.add_child(drops)
	view.follow_cut(drops, piece)
	if not cut_drips.has(id):
		cut_drips[id] = []
		drips[id] = drops
	cut_drips[id].append({"piece": piece, "node": drops})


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


## The trees and rocks of the layout (layout.gd: seeded, visual only, kept clear of the fire spot, the starts,
## the pot spots, the note and the corpses, apart from each other, and never hiding what must be found).
func _build_scenery() -> void:
	var holder := Node3D.new()
	holder.name = "Scenery"
	add_child(holder)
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
	var made := 0
	for entry in layout["trees"]:
		made += 1
		var at: Vector2 = entry["at"]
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
		scenery_trees.append(tree)
	var rock_material := _flat_material(_color(config["rocks"]["color"]))
	made = 0
	for entry in layout["rocks"]:
		made += 1
		var at: Vector2 = entry["at"]
		var size := float(entry["size"])
		var box := BoxMesh.new()
		box.size = Vector3(size, size * 0.55, size * float(entry["depth"]))
		var rock := MeshInstance3D.new()
		rock.name = "Rock%d" % made
		rock.mesh = box
		rock.material_override = rock_material
		holder.add_child(rock)
		rock.position = Vector3(at.x, box.size.y / 2.0, at.y)
		rock.rotation.y = float(entry["yaw"])
		scenery_rocks.append(rock)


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
	var handle_material: StandardMaterial3D = handle_node.material_override
	handle_material.emission_enabled = true
	handle_material.emission = _color(handle_cfg["color"])
	handle_material.emission_energy_multiplier = float(handle_cfg["emission_energy"])
	handle_node.name = "Handle"
	var handle_at: Array = handle_cfg["at"]
	handle_node.position = Vector3(float(handle_at[0]), float(handle_at[1]), float(handle_at[2]))
	pot_node.add_child(handle_node)
	_build_glint(handle_cfg)
	_sync_pot()


## The sparkle over the pot's handle: two crossed bars and a bead (it grows and shrinks, _tick_glint).
func _build_glint(handle_cfg: Dictionary) -> void:
	var cfg: Dictionary = handle_cfg["glint"]
	glint = Node3D.new()
	glint.name = "Glint"
	var material := StandardMaterial3D.new()
	material.albedo_color = _color(cfg["color"])
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bar := float(cfg["bar_m"])
	var thick := float(cfg["bar_thick_m"])
	for size in [Vector3(bar, thick, thick), Vector3(thick, bar, thick)]:
		var mesh := BoxMesh.new()
		mesh.size = size
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material
		glint.add_child(node)
	var bead := SphereMesh.new()
	bead.radius = float(cfg["bead_radius_m"])
	bead.height = bead.radius * 2.0
	var bead_node := MeshInstance3D.new()
	bead_node.mesh = bead
	bead_node.material_override = material
	glint.add_child(bead_node)
	var at: Array = handle_cfg["at"]
	glint.position = Vector3(float(at[0]) + float((handle_cfg["size_m"] as Array)[0]) * 0.3, float(cfg["height_m"]), float(at[2]))
	glint.visible = false
	pot_node.add_child(glint)


## The fuel pickups of the layout: a little bundle of sticks of the item's colour with its name over it.
func _build_fuel() -> void:
	fuel_holder = Node3D.new()
	fuel_holder.name = "Fuel"
	add_child(fuel_holder)
	for entry in layout["fuel"]:
		_spawn_fuel(String(entry["id"]), entry["at"])


func _spawn_fuel(id: String, at: Vector2) -> void:
	var look: Dictionary = config["fuel"]["label"]
	var node := Node3D.new()
	node.name = "Fuel_" + id
	var material := _flat_material(_fuel_color(id))
	for i in 3:
		var stick := CylinderMesh.new()
		stick.top_radius = 0.035
		stick.bottom_radius = 0.035
		stick.height = 0.7
		var mesh := MeshInstance3D.new()
		mesh.mesh = stick
		mesh.material_override = material
		mesh.rotation = Vector3(0.0, deg_to_rad(40.0 * i), PI / 2.0)
		mesh.position.y = 0.04 + 0.05 * (i % 2)
		node.add_child(mesh)
	var label := Label3D.new()
	label.name = "Name"
	label.text = GroundItems.name_of(id)
	label.font = FONT
	label.font_size = int(look["font_size"])
	label.pixel_size = float(look["pixel_size"])
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.shaded = false
	label.no_depth_test = true
	label.outline_size = 10
	label.outline_modulate = Color(0.08, 0.06, 0.1)
	label.modulate = _color(look["color"])
	label.position.y = float(look["height_m"])
	node.add_child(label)
	fuel_holder.add_child(node)
	node.position = Vector3(at.x, 0.0, at.y)
	fuel_pickups.append({"id": id, "at": at, "node": node})


## How much fuel the players can still get: held, lying as a pickup, or dropped on the ground.
func fuel_obtainable() -> int:
	var n := fuel_pickups.size()
	for entry in GameState.inventory.items():
		if String(Content.item(String(entry["id"])).get("kind", "")) == "fuel":
			n += int(entry["count"])
	if ground_items != null:
		for i in ground_items.count():
			if String(Content.item(ground_items.id_of(i)).get("kind", "")) == "fuel":
				n += 1
	return n


## Once the fire has been lit, at least burn.keep_obtainable fuel is always obtainable: when fewer are,
## pickups are added (on the layout's spare spots first, then on a ring round the fire).
func _ensure_fuel() -> void:
	if not lit_once or fuel_holder == null:
		return
	var cfg: Dictionary = config["burn"]
	var guard := 0
	while fuel_obtainable() < int(cfg["keep_obtainable"]) and guard < 16:
		guard += 1
		var reserve: Array = layout.get("fuel_reserve", [])
		var at: Vector2
		if _refills < reserve.size():
			at = reserve[_refills]
		else:
			var angle := 0.8 + 1.9 * float(_refills - reserve.size())
			at = fire_at + Vector2(cos(angle), sin(angle)) * float(cfg["refill"]["ring_m"])
			var box := walk_bounds()
			at = Vector2(clampf(at.x, box.position.x, box.end.x), clampf(at.y, box.position.y, box.end.y))
		var kinds: Array = config["fuel"]["items"]
		_spawn_fuel(String(kinds[_refills % kinds.size()]), at)
		_refills += 1


## The first note, flat on the ground in plain sight (not there if the notebook has it already).
func _build_note() -> void:
	var cfg: Dictionary = config["note"]
	note_taken = GameState.inventory.count(String(cfg["item"])) > 0
	if note_taken:
		return
	note_node = _note_node("Note", note_at, float(cfg["yaw_deg"]))


## A sheet of paper flat on the ground at `at`, with the note's label over it (the first note's look; every
## note on the ground has it).
func _note_node(node_name: String, at: Vector2, yaw_deg: float) -> Node3D:
	var cfg: Dictionary = config["note"]
	var size: Array = cfg["size_m"]
	var paper := BoxMesh.new()
	paper.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
	var node := Node3D.new()
	node.name = node_name
	var sheet := Traveler.gray_mesh(paper, _color(cfg["color"]))
	sheet.position.y = float(size[1]) / 2.0 + 0.01
	node.add_child(sheet)
	var label := Label3D.new()
	label.name = "Name"
	label.text = String(cfg["label"])
	label.font = FONT
	label.font_size = int(config["fuel"]["label"]["font_size"])
	label.pixel_size = float(config["fuel"]["label"]["pixel_size"])
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.shaded = false
	label.no_depth_test = true
	label.outline_size = 10
	label.outline_modulate = Color(0.08, 0.06, 0.1)
	label.modulate = _color(config["fuel"]["label"]["color"])
	label.position.y = float(cfg["label_height_m"])
	node.add_child(label)
	add_child(node)
	node.position = Vector3(at.x, 0.0, at.y)
	node.rotation.y = deg_to_rad(yaw_deg)
	return node


## The recipe notes of the layout that the notebook does not hold yet, lying on the ground.
func _build_recipe_notes() -> void:
	var made := 0
	for entry in layout["recipe_notes"]:
		made += 1
		if GameState.inventory.count(String(entry["id"])) > 0:
			continue
		var at: Vector2 = entry["at"]
		var node := _note_node("RecipeNote%d" % made, at, 20.0 + 47.0 * made)
		recipe_note_pickups.append({"id": String(entry["id"]), "at": at, "node": node})


func _build_fire_view() -> void:
	fire_view = FireView.new()
	fire_view.setup(config["fire"], config["fuel"])
	fire_view.burn_cfg = config["burn"]
	add_child(fire_view)
	fire_view.position = Vector3(fire_at.x, 0.0, fire_at.y)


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
