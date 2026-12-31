extends RefCounted
## The numbers of the nuclear bomb show (K6b-3) as pure functions of time: no nodes, no mountain names. nuke_view.gd and nuke_far.gd
## only put them on screen, so the claims about the show (one white flash that never brightens again, a cloud that only grows, a
## light that fades steadily, a boom that comes late) can be tested on these alone. Data: camp.walk.threat.cutscene.shows.nuke.


# ---- The near show ----

## The white over the whole picture, `t` seconds after the flash began: 1 at once, then a slow ease down to 0 in flash_s. 0 before.
static func flash_level(t: float, flash_s: float) -> float:
	if t < 0.0:
		return 0.0
	return 1.0 - smoothstep(0.0, 1.0, clampf(t / maxf(flash_s, 0.001), 0.0, 1.0))


## The glare that stays behind the flash (the lit sky, the light on the ground): 1 at the flash, 0 at glare_s, only falling.
static func glare_level(t: float, glare_s: float) -> float:
	if t < 0.0:
		return 0.0
	return pow(1.0 - clampf(t / maxf(glare_s, 0.001), 0.0, 1.0), 1.5)


## How bright the whole picture is from the flash on: the white over the glare. It starts at 1 and never rises.
static func brightness(t: float, flash_s: float, glare_s: float) -> float:
	return lerpf(glare_level(t, glare_s), 1.0, flash_level(t, flash_s))


## 0..1 of the way the bomb has come at `u` (0..1) of its fall: it speeds up (ease > 1: the distance left shrinks faster and faster).
static func bomb_u(u: float, ease_power: float) -> float:
	return 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), ease_power)


## Where the bomb is at `u` of its fall, from `from` to `to` (both over the fire spot).
static func bomb_pos(u: float, from: Vector3, to: Vector3, ease_power: float) -> Vector3:
	return from.lerp(to, bomb_u(u, ease_power))


## How far the camera is tipped up `t` seconds into the fall (which lasts beat_s): up over in_s, held, and back over the last back_s.
static func tilt_deg(t: float, beat_s: float, tilt: float, in_s: float, back_s: float) -> float:
	return tilt * smoothstep(0.0, maxf(in_s, 0.001), t) * (1.0 - smoothstep(beat_s - maxf(back_s, 0.001), beat_s, t))


## The helicopter's loudness while it flees: falls by db_per_m for every metre it is away, never below floor_db.
static func flee_db(away_m: float, db_per_m: float, floor_db: float) -> float:
	return maxf(away_m * db_per_m, floor_db)


## The siren under the line (dB) at `u` through the line: sinks to low_db in the first quarter, stays, and goes down to silence at the end.
static func siren_db(u: float, loud_db: float, low_db: float, silent_db: float) -> float:
	return lerpf(lerpf(loud_db, low_db, smoothstep(0.0, 0.25, u)), silent_db, smoothstep(0.8, 1.0, u))


# ---- The distant view ----

## The town lights `t` seconds after the boom reached them: [[t, level], ...] linear between: they flicker once and go out.
static func lights_level(t: float, keys: Array) -> float:
	if t <= float((keys[0] as Array)[0]):
		return float((keys[0] as Array)[1])
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if t <= float(b[0]):
			var span := maxf(float(b[0]) - float(a[0]), 0.0001)
			return lerpf(float(a[1]), float(b[1]), (t - float(a[0])) / span)
	return float((keys[keys.size() - 1] as Array)[1])


## The shaking of the camera `t` seconds after the boom, in degrees (x, y): a rumble that dies away.
static func shake(t: float, amp_deg: float, decay_s: float) -> Vector2:
	if t < 0.0:
		return Vector2.ZERO
	var fade := exp(-t / maxf(decay_s, 0.001)) * smoothstep(0.0, 0.05, t)
	return Vector2(sin(t * 37.0) + 0.6 * sin(t * 61.0 + 1.0), sin(t * 29.0 + 2.0) + 0.5 * sin(t * 53.0)) * amp_deg * fade * 0.6


## Where the shock front is `t` seconds after the cut: it reaches `reach_m` (the camera) at boom_at_s and goes on a little beyond.
static func shock_r(t: float, reach_m: float, boom_at_s: float) -> float:
	var u := maxf(t, 0.0) / maxf(boom_at_s, 0.001)
	if u <= 1.0:
		return reach_m * (1.0 - pow(1.0 - u, 2.0))
	return reach_m * (1.0 + 0.25 * (u - 1.0))


## The pale ring in the air over the shock: its radius is ring_scale times the front's; its opacity swells and goes by ring_s.
static func ring_alpha(t: float, ring_s: float) -> float:
	var u := clampf(t / maxf(ring_s, 0.001), 0.0, 1.0)
	return smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.45, 1.0, u))


## The mushroom cloud `tn` (0..1) of the way through the distant view. `c` is the data's far.cloud. Heights and widths are in
## metres over the ground at the fire spot. Everything that is a size only grows; heat and light only fall.
##   head_y/head_r   the middle and radius of the head (a fireball that becomes a cap)
##   cap_u           0 a ball .. 1 a dome with a rolled rim
##   stem_u/stem_top/stem_r    the stem of dust the head pulls up
##   collar_u/collar_y/collar_r the second, smaller collar on the stem
##   base_r/base_h   the skirt of dust at the foot
##   heat 0..1 (the glow in it), light 0..1 (what the fireball lights it with), shear (m, the wind's lean), roll (the vortex's turning)
##   fb_r/fb_alpha   the fireball's ball while it is one; glow_alpha its halo
##   extent_h/extent_w  how tall and wide the whole cloud is
static func cloud(tn: float, c: Dictionary) -> Dictionary:
	var t := clampf(tn, 0.0, 1.0)
	var y0 := float(c["head_y_m"][0])
	var y1 := float(c["head_y_m"][1])
	var r0 := float(c["head_r_m"][0])
	var r1 := float(c["head_r_m"][1])
	var head_y := y0 + (y1 - y0) * (0.82 * (1.0 - pow(1.0 - t, 2.0)) + 0.18 * t)
	var head_r := r0 + (r1 - r0) * pow(t, 0.62)
	var cap_u := smoothstep(float(c["cap_from"]), float(c["cap_to"]), t)
	var stem_u := smoothstep(float(c["stem_from"]), float(c["stem_to"]), t)
	var stem_top := maxf(head_y - head_r * 0.3, 0.0)
	var collar_u := smoothstep(float(c["collar_from"]), float(c["collar_to"]), t)
	var heat := pow(1.0 - t, float(c["heat_power"]))
	return {
		"tn": t, "head_y": head_y, "head_r": head_r, "cap_u": cap_u, "stem_u": stem_u, "stem_top": stem_top,
		"stem_r": head_r * lerpf(0.34, 0.15, t), "collar_u": collar_u, "collar_y": stem_top * 0.5, "collar_r": head_r * 0.42,
		"base_r": lerpf(r0 * 1.4, r1 * 0.55, smoothstep(0.0, 0.6, t)), "base_h": lerpf(r0 * 0.2, r1 * 0.09, smoothstep(0.0, 0.6, t)),
		"heat": heat, "light": clampf(1.0 - t / float(c["light_end"]), 0.0, 1.0),
		"shear": float(c["shear_m"]) * pow(t, 1.6), "roll": float(c["roll"]) * t,
		"fb_r": head_r * 0.85 * (1.0 - smoothstep(0.1, 0.45, t)), "fb_alpha": 1.0 - smoothstep(0.18, 0.46, t),
		"glow_alpha": 1.0 - smoothstep(0.0, 0.5, t), "extent_h": head_y + head_r * 0.95, "extent_w": head_r * 2.3,
	}
