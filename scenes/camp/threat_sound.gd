extends RefCounted
## The placeholder rotor of the searchlight helicopter (K6a), made in code like steam_sound.gd's "tsss": a low hum
## whose loudness beats at the blade rate. It is one second long and loops with no click, so every pitch in it is a
## whole number of cycles a second and the blade rate is one too: the end of the loop meets its start in value and in
## slope. K6b-3: the loop is also turned so that it BEGINS at a rising zero crossing (a player that starts it starts it
## at silence, not in the middle of a swing), and the camp never sends a jump of level to it (rotor_gain.gd). The camp
## plays it on the SFX bus and sets its volume from the helicopter's loudness. Data: camp.walk.threat.sound.

const VOLUME := 0.8  ## of full scale (the player's volume_db does the rest)


static func make(cfg: Dictionary) -> AudioStreamWAV:
	var rate := int(cfg["mix_rate"])
	var seconds := float(cfg["length_s"])
	var count := int(rate * seconds)
	var blade := maxf(roundf(float(cfg["blade_hz"]) * seconds), 1.0) / seconds  # (a whole number of beats in the loop)
	var wave := PackedFloat32Array()
	wave.resize(count)
	for i in count:
		var t := float(i) / rate
		var beat := 0.5 + 0.5 * cos(TAU * blade * t)  # the chop: loud at each blade
		beat = beat * beat
		var hum := 0.55 * sin(TAU * 62.0 * t) + 0.3 * sin(TAU * 124.0 * t + 0.7) + 0.15 * sin(TAU * 211.0 * t + 1.9)
		var buzz := 0.25 * sin(TAU * 341.0 * t) * sin(TAU * 29.0 * t + 0.3)
		wave[i] = (hum + buzz) * (0.25 + 0.75 * beat)
	var start := _quiet_start(wave)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(clampf(wave[(i + start) % count] * VOLUME, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	return stream


## The sample at which the loop is cut open: the one nearest to zero among those where the wave is rising (a periodic wave
## read from anywhere else round the circle is still the same wave, with the same seam).
static func _quiet_start(wave: PackedFloat32Array) -> int:
	var count := wave.size()
	var best := 0
	var best_value := INF
	for i in count:
		var next := wave[(i + 1) % count]
		if next > wave[i] and absf(wave[i]) < best_value:
			best_value = absf(wave[i])
			best = i
	return best
