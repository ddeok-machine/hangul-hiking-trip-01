extends RefCounted
## The placeholder sounds of the nuclear bomb (K6b-3), made in code like gun_sound.gd: an air-raid siren that wails up and
## down (a loop that begins and ends at silence-crossing with the same pitch, so it has no click), the falling whistle of the
## bomb, and the boom that comes late over the ground: a deep crack and a long rolling rumble. Any of them is replaced by an own
## recording (sfx_files.gd: siren, bomb_fall, nuke_boom). Data: camp.walk.threat.cutscene.shows.nuke.sound. Nothing here plays;
## nuke_view.gd and nuke_far.gd do.

const VOLUME := 0.9  ## of full scale (the players' volume_db does the rest)


## The wail: the pitch rises from the data's low to its high and falls back once in siren_s, with the harmonics of a horn. The
## loop is a whole number of cycles of the carrier, so its end meets its start in value and slope.
static func make_siren(cfg: Dictionary) -> AudioStreamWAV:
	var rate := int(cfg["mix_rate"])
	var seconds := float(cfg["siren_s"])
	var count := int(rate * seconds)
	var lo := float((cfg["siren_hz"] as Array)[0])
	var hi := float((cfg["siren_hz"] as Array)[1])
	var phase := PackedFloat32Array()
	phase.resize(count + 1)
	var acc := 0.0
	for i in count + 1:
		phase[i] = acc
		var u := float(i) / float(count)
		acc += TAU * lerpf(lo, hi, 0.5 - 0.5 * cos(TAU * u)) / rate
	var fix := roundf(phase[count] / TAU) * TAU / maxf(phase[count], 0.001)  # (a whole number of cycles in all)
	var out := PackedFloat32Array()
	out.resize(count)
	for i in count:
		var p := phase[i] * fix
		out[i] = (sin(p) + 0.35 * sin(2.0 * p + 0.2) + 0.15 * sin(3.0 * p + 0.5)) * 0.6
	return _wav(out, rate, true)


## The bomb's whistle: a high thin note that slides down as it comes, with a little shake in it, and under it the rush of air,
## both swelling to the end. It is longer than the fall, so it never ends by itself.
static func make_whistle(cfg: Dictionary) -> AudioStreamWAV:
	var rate := int(cfg["mix_rate"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg["seed"])
	var seconds := float(cfg["whistle_s"])
	var count := int(rate * seconds)
	var from_hz := float((cfg["whistle_hz"] as Array)[0])
	var to_hz := float((cfg["whistle_hz"] as Array)[1])
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	var low := 0.0
	for i in count:
		var t := float(i) / rate
		var u := clampf(t / seconds, 0.0, 1.0)
		var hz := lerpf(from_hz, to_hz, pow(u, 0.7)) * (1.0 + 0.025 * sin(TAU * 6.5 * t))
		phase += TAU * hz / rate
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.25
		var swell := 0.06 + 0.94 * pow(u, 2.2)
		var tone := (sin(phase) + 0.25 * sin(2.0 * phase)) * swell
		var rush := low * 1.4 * pow(u, 3.0)
		out[i] = (tone * 0.7 + rush * 0.5) * smoothstep(0.0, 0.03, t)
	return _wav(out, rate, false)


## The boom: a crack and a body blow of low sine at once, then a long rolling rumble of brown noise that swells and ebbs and
## dies away. Normalised, with a ramp over its first few ms and its last half second.
static func make_boom(cfg: Dictionary) -> AudioStreamWAV:
	var rate := int(cfg["mix_rate"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg["seed"]) + 1
	var seconds := float(cfg["boom_s"])
	var count := int(rate * seconds)
	var out := PackedFloat32Array()
	out.resize(count)
	var last := 0.0
	var crack_low := 0.0
	var brown := 0.0
	var phase := 0.0
	var peak := 0.001
	var roll_phase := rng.randf() * TAU
	for i in count:
		var t := float(i) / rate
		var n := rng.randf_range(-1.0, 1.0)
		crack_low += (n - crack_low) * 0.35
		var crack := (crack_low * 1.6 + (n - last) * 0.4) * exp(-t / 0.045)
		last = n
		phase += TAU * lerpf(70.0, 26.0, clampf(t / 0.7, 0.0, 1.0)) / rate
		var blow := sin(phase) * exp(-t / 0.55) * 1.3
		brown += (n - brown) * 0.02
		var swell := 0.55 + 0.45 * sin(TAU * 0.8 * t + roll_phase) * sin(TAU * 0.31 * t + 1.1)
		var rolls := 0.6 + 0.4 * sin(TAU * 2.3 * t + 2.0) * sin(TAU * 1.7 * t)  # (the second, quicker rolling over the first)
		var rumble := brown * 9.0 * swell * rolls * smoothstep(0.0, 0.5, t) * exp(-t / 3.6)
		out[i] = tanh(crack + blow + rumble) * smoothstep(0.0, 0.004, t) * (1.0 - smoothstep(seconds - 0.6, seconds, t))
		peak = maxf(peak, absf(out[i]))
	for i in count:
		out[i] = out[i] / peak * 0.95
	return _wav(out, rate, false)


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
