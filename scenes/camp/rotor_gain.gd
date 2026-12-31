extends RefCounted
## The smoothed loudness of a looping sound (K6b-3): a level that jumps (a sweep's first loudness, a helicopter that hangs
## over the camp at once, a menu) is never sent to the player as a step: it moves toward its goal at a limited number of dB a
## second, rises from silence on a fade-in, and falls to silence on a fade-out before the sound is stopped or paused. The
## step of a level a frame is a click in a loud loop; this takes it out. Data: camp.walk.threat.sound.
##
##   step(goal_db, on, delta)   the level now, in dB (floor_db is silence)
##   silent()                   true once it has faded to the floor: the player may be paused or stopped without a click

var db := -80.0
var floor_db := -80.0
var rise_db_s := 150.0  ## the most it rises in a second
var slew_db_s := 60.0  ## the most it falls in a second while the sound is on
var fall_db_s := 300.0  ## the most it falls in a second once the sound is told off


func _init(cfg: Dictionary) -> void:
	floor_db = float(cfg["floor_db"])
	rise_db_s = float(cfg["rise_db_s"])
	slew_db_s = float(cfg["slew_db_s"])
	fall_db_s = float(cfg["fall_db_s"])
	db = floor_db


func step(goal_db: float, on: bool, delta: float) -> float:
	var goal := goal_db if on else floor_db
	var d := maxf(delta, 0.0)
	if goal > db:
		db = minf(db + rise_db_s * d, goal)
	else:
		db = maxf(db - (slew_db_s if on else fall_db_s) * d, goal)
	return db


func silent() -> bool:
	return db <= floor_db + 0.5


func reset() -> void:
	db = floor_db
