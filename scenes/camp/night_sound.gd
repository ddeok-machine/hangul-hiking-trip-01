extends RefCounted
## The placeholder crackle of the sleeping camp's embers (K7), made in code like threat_sound.gd's rotor: a quiet bed of
## soft noise with small pops now and then. It loops with no click: the first and last few milliseconds are tapered to
## silence, so the end meets the start at zero. The camp plays it on the SFX bus, rises it from silence and lets it fade
## out through rotor_gain.gd's smoothed level. Data: camp.walk.night.ending.sound.

const VOLUME := 0.7  ## of full scale (the player's volume_db does the rest)
const TAPER_S := 0.01


static func make(cfg: Dictionary) -> AudioStreamWAV:
	var rate := int(cfg["mix_rate"])
	var count := int(rate * float(cfg["length_s"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.get("seed", 77))
	var wave := PackedFloat32Array()
	wave.resize(count)
	var low := 0.0
	for i in count:  # (a bed of soft, low-passed noise)
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.08)
		wave[i] = low * 0.35
	var pops := int(float(cfg["pops_per_s"]) * float(cfg["length_s"]))
	for p in pops:  # (the pops: a click with a fast decay)
		var at := rng.randi_range(0, count - 1)
		var strength := rng.randf_range(0.3, 1.0)
		var length := int(rate * rng.randf_range(0.004, 0.018))
		for k in length:
			if at + k >= count:
				break
			wave[at + k] += strength * rng.randf_range(-1.0, 1.0) * exp(-5.0 * float(k) / float(length))
	var taper := maxi(int(rate * TAPER_S), 1)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var edge := minf(float(mini(i, count - 1 - i)) / float(taper), 1.0)
		data.encode_s16(i * 2, int(clampf(wave[i] * edge * VOLUME, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	return stream
