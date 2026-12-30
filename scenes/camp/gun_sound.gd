extends RefCounted
## The placeholder sounds of the door gun (K6b-2), made in code like threat_sound.gd's rotor: a hard, dry crack with a low thump
## (the shot, loud from its first sample so it lands with the flash), its echo off the mountain, the mechanical clatter that
## runs under a burst (it loops, one tick for every round), and the three impacts (dirt, flesh, metal) and the tinkle of a
## brass case. Data: camp.walk.threat.cutscene.shows.gun.sound. Nothing here plays; gun_view.gd does.

const VOLUME := 0.85  ## of full scale (the players' volume_db does the rest)


## {shot, echo, clatter, dirt, flesh, metal, tinkle}: AudioStreamWAV of the data's mix_rate. The clatter loops.
static func make(cfg: Dictionary) -> Dictionary:
	var rate := int(cfg["mix_rate"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg["seed"])
	return {
		"shot": _wav(_shot(rate, rng, float(cfg["shot_s"])), rate, false),
		"echo": _wav(_echo(rate, rng, float(cfg["echo_s"])), rate, false),
		"clatter": _wav(_clatter(rate, rng, int(cfg["clatter_ticks"]), float(cfg["clatter_tick_s"]), float(cfg["clatter_late_s"])), rate, true),
		"dirt": _wav(_dirt(rate, rng, float(cfg["impact_s"])), rate, false),
		"flesh": _wav(_flesh(rate, rng, float(cfg["impact_s"]) * 1.3), rate, false),
		"metal": _wav(_metal(rate, rng, float(cfg["impact_s"]) * 1.8), rate, false),
		"tinkle": _wav(_tinkle(rate, float(cfg["tinkle_s"])), rate, false),
	}


static func _wav(samples: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] * VOLUME, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


## The crack (the high edge of the noise, dying in 12 ms), the body of the blast (the low end, 50 ms) and the thump (a sine falling
## from 140 to 50 Hz): all at full strength from the first sample.
static func _shot(rate: int, rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var count := int(rate * seconds)
	var out := PackedFloat32Array()
	out.resize(count)
	var last := 0.0
	var low := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i) / rate
		var n := rng.randf_range(-1.0, 1.0)
		var crack := (n - last) * exp(-t / 0.012)
		last = n
		low += (n - low) * 0.3
		var body := low * exp(-t / 0.05) * 1.3
		phase += TAU * lerpf(140.0, 50.0, clampf(t / 0.12, 0.0, 1.0)) / rate
		var thump := sin(phase) * exp(-t / 0.07)
		out[i] = tanh((crack * 0.7 + body * 0.6 + thump * 0.9) * 1.6)
	return out


## The shot as the mountain gives it back: dull, slow to swell and long to die.
static func _echo(rate: int, rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var count := int(rate * seconds)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	for i in count:
		var t := float(i) / rate
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.06
		var swell := smoothstep(0.0, 0.012, t) * exp(-t / 0.22)
		out[i] = (low * 2.2 * swell + sin(TAU * 70.0 * t) * 0.4 * exp(-t / 0.3) * smoothstep(0.0, 0.02, t)) * 0.6
	return out


## `ticks` ticks of the bolt, `tick_s` apart (a whole number of them, so it loops without a click), each a ring of two metal tones
## and a click, `late_s` after the round it belongs to.
static func _clatter(rate: int, rng: RandomNumberGenerator, ticks: int, tick_s: float, late_s: float) -> PackedFloat32Array:
	var count := int(rate * tick_s * float(ticks))
	var out := PackedFloat32Array()
	out.resize(count)
	for i in count:
		var t := float(i) / rate - late_s
		var k := fposmod(t, tick_s)
		var v := sin(TAU * 1900.0 * k) * exp(-k / 0.012) * 0.4 + sin(TAU * 3100.0 * k) * exp(-k / 0.008) * 0.25
		v += rng.randf_range(-1.0, 1.0) * exp(-k / 0.004) * 0.5
		out[i] = v * 0.7
	return out


static func _dirt(rate: int, rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var count := int(rate * seconds)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	for i in count:
		var t := float(i) / rate
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.12
		out[i] = (low * 2.0 * exp(-t / 0.04) + sin(TAU * 90.0 * t) * 0.5 * exp(-t / 0.05)) * smoothstep(0.0, 0.002, t)
	return out


static func _flesh(rate: int, rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var count := int(rate * seconds)
	var out := PackedFloat32Array()
	out.resize(count)
	var low := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i) / rate
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.2
		phase += TAU * lerpf(110.0, 60.0, clampf(t / 0.1, 0.0, 1.0)) / rate
		var squelch := low * (0.5 + 0.5 * sin(TAU * 38.0 * t)) * exp(-t / 0.1) * 0.7
		out[i] = (sin(phase) * exp(-t / 0.06) * 0.7 + low * exp(-t / 0.08) * 0.8 + squelch) * smoothstep(0.0, 0.002, t)
	return out


static func _metal(rate: int, rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var count := int(rate * seconds)
	var out := PackedFloat32Array()
	out.resize(count)
	for i in count:
		var t := float(i) / rate
		var ring := sin(TAU * 1450.0 * t) * exp(-t / 0.09) * 0.5 + sin(TAU * 2310.0 * t) * exp(-t / 0.06) * 0.4 + sin(TAU * 3777.0 * t) * exp(-t / 0.04) * 0.25
		out[i] = ring + rng.randf_range(-1.0, 1.0) * exp(-t / 0.003) * 0.6
	return out


## Three small pings, a brass case landing and rolling.
static func _tinkle(rate: int, seconds: float) -> PackedFloat32Array:
	var count := int(rate * seconds)
	var out := PackedFloat32Array()
	out.resize(count)
	for i in count:
		var t := float(i) / rate
		var v := 0.0
		for ping in [[0.0, 5200.0], [0.07, 6100.0], [0.15, 4700.0]]:
			var k := t - float(ping[0])
			if k >= 0.0:
				v += sin(TAU * float(ping[1]) * k) * exp(-k / 0.03) * 0.4
		out[i] = v
	return out
