extends RefCounted
## The win sequence's clock (D5; data: disaster.scene.win), with no nodes. After the win:
## "settle" (settle_s: the bombs are gone, the shaking fades, the ash thins, the glow dims), "glint"
## (the key lies on the rock for key.glint_s), "wait" (after_take_s: the key is taken, its "+1 열쇠"
## floats), "fade" (fade_s to black), then "hold" (the next scene is not built) or "handed_off".
## `tick()` returns the events that happened, in order: "key_shown", "key_taken", "fade_started",
## "faded". The scene does the rest (the key node, the backpack, the bank, the black).

const SETTLE := "settle"
const GLINT := "glint"
const WAIT := "wait"
const FADE := "fade"
const BLACK := "black"  ## the screen is black, the scene decides: hold or hand off

var config: Dictionary = {}
var phase := SETTLE
var elapsed := 0.0  ## seconds in the current phase


func _init(win_config: Dictionary) -> void:
	config = win_config


func settle_seconds() -> float:
	return float(config["settle_s"])


func glint_seconds() -> float:
	return float(config["key"]["glint_s"])


func after_take_seconds() -> float:
	return float(config["after_take_s"])


func fade_seconds() -> float:
	return float(config["fade_s"])


## The text the hold line shows for the next scene's id.
func hold_text(target_id: String) -> String:
	return String(config["hold_text"]) % target_id


## K0b: what both travelers carry out, in GameState's `carried` shape: each lane's lost parts
## (body_state.export_state) and death_cause. A traveler with no lane (solo's partner) is whole and
## alive. Copies of plain data only.
func carried_state(lanes: Array) -> Dictionary:
	var out: Dictionary = GameState.whole_carried()
	for lane in lanes:
		out[lane.id] = {"lost": lane.body.export_state(), "death_cause": String(lane.death_cause)}
	return out


## The scene file the data maps `target_id` to, "" if it names none or the file is missing.
func scene_path(target_id: String) -> String:
	var path := String(config.get("scene_paths", {}).get(target_id, ""))
	return path if path != "" and ResourceLoader.exists(path) else ""


## 0..1 through the settle (the look and the shake follow the scene's own blend).
func settle_progress() -> float:
	return clampf(elapsed / maxf(settle_seconds(), 0.001), 0.0, 1.0) if phase == SETTLE else 1.0


## 0 (clear) to 1 (black).
func fade_alpha() -> float:
	if phase == BLACK:
		return 1.0
	if phase != FADE:
		return 0.0
	return clampf(elapsed / maxf(fade_seconds(), 0.001), 0.0, 1.0)


## How long into the glint the key is (0..1), for its pulse.
func glint_progress() -> float:
	return clampf(elapsed / maxf(glint_seconds(), 0.001), 0.0, 1.0) if phase == GLINT else 0.0


## Lets `delta` seconds pass. A long delta runs through several phases.
func tick(delta: float) -> Array[String]:
	var events: Array[String] = []
	elapsed += delta
	var moved := true
	while moved:
		moved = false
		match phase:
			SETTLE:
				if elapsed >= settle_seconds():
					elapsed -= settle_seconds()
					phase = GLINT
					events.append("key_shown")
					moved = true
			GLINT:
				if elapsed >= glint_seconds():
					elapsed -= glint_seconds()
					phase = WAIT
					events.append("key_taken")
					moved = true
			WAIT:
				if elapsed >= after_take_seconds():
					elapsed -= after_take_seconds()
					phase = FADE
					events.append("fade_started")
					moved = true
			FADE:
				if elapsed >= fade_seconds():
					elapsed = 0.0
					phase = BLACK
					events.append("faded")
	return events
