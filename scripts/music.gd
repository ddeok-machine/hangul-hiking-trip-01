extends Node
## The music engine. A scene asks for a playlist by id (data/mountains/<id>.json, "music");
## the engine plays its OGG tracks on the Music bus, crossfading each into the next and
## wrapping to the first after the last. Playlists change with a crossfade, and fade out.
##
## Two AudioStreamPlayers alternate: one carries the current track, the other the track
## fading out. Crossfades are equal-power (amplitudes sin/cos of the fade position, then
## linear_to_db), not a linear dB ramp. The schedule runs from an internal clock that
## _process advances (tests call advance() themselves), so it does not depend on the audio
## driver, which under --headless does not advance playback.
##
## No scene-specific code here: ids and paths come from the data.

signal track_started(playlist: String, index: int)

const SILENT_DB := -80.0
## Fades and trigger times closer than this (seconds) count as reached.
const EPS := 0.000001
## Most events one advance() call works through (a guard against a zero-length loop).
const MAX_EVENTS := 64

## --music-debug prints debug_line() once a second.
const DEBUG_FLAG := "--music-debug"

## True prints the debug line every second (set from the launch argument).
var debug := false
var _debug_left := 0.0

## Which mountain's "music" block to read.
var mountain_id := "hallasan"
## False: _process does not advance the clock (the tests call advance()).
var auto_advance := true
## Tests only: a music block used in place of the mountain's.
var config_override: Dictionary = {}
## Skip play() whatever the display server is (tests only).
var force_skip := false
## How many warnings the engine raised (a missing playlist, a bad or unloadable path).
var warnings := 0
## The two players, both on the Music bus.
var players: Array[AudioStreamPlayer] = []

var _playlist := ""
var _entries: Array = []  ## [{stream, volume_db, length, path}] of the playlist, bad entries left out
var _index := -1
var _cur := -1  ## the player that carries the current track, or -1
var _out := -1  ## the player fading out, or -1
var _gain: Array[float] = [0.0, 0.0]  ## linear amplitude 0..1 per player
var _offset: Array[float] = [0.0, 0.0]  ## the entry's volume_db per player
var _on: Array[bool] = [false, false]  ## started and not stopped (the player's own "playing" is not reliable headless)
var _clock := 0.0  ## seconds into the current track
var _trigger_at := INF  ## clock time at which the next track starts
var _next_fade := 0.0  ## the crossfade that starts then
var _fading := false
var _fade_t := 0.0
var _fade_len := 0.0
var _out_from := 1.0  ## the outgoing player's gain when the fade began


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # pausing the tree must not stop the music


func _ready() -> void:
	debug = OS.get_cmdline_args().has(DEBUG_FLAG) or OS.get_cmdline_user_args().has(DEBUG_FLAG)
	if debug:
		print("[music] debug on. skips_playback=%s display=%s music_block=%s" % [skips_playback(), DisplayServer.get_name(), str(_config().get("playlists", {}).keys())])
		print("[music] audio: driver=%s device=%s of %s mix_rate=%.0f latency=%.3f" % [ProjectSettings.get_setting("audio/driver/driver", "(default)"), AudioServer.output_device, str(AudioServer.get_output_device_list()), AudioServer.get_mix_rate(), AudioServer.get_output_latency()])
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.name = "Player%d" % i
		player.bus = Settings.BUS_MUSIC
		add_child(player)
		players.append(player)


func _process(delta: float) -> void:
	if auto_advance:
		advance(delta)
	if debug:
		_debug_left -= delta
		if _debug_left <= 0.0:
			_debug_left = 1.0
			print(debug_line())


# ---- Public API ----

## Plays playlist `id`. Already playing: nothing happens (a scene restart keeps the music).
## Otherwise crossfades from what plays into track 0, or fades in from silence, over
## `fade_s` (default: change_fade_s). A playlist with no usable track acts as fade_out().
func play_playlist(id: String, fade_s: float = -1.0) -> void:
	if id != "" and id == _playlist:
		return
	var entries: Variant = _load_playlist(id)
	if entries == null:
		return  # unknown id: warned, what plays goes on
	if (entries as Array).is_empty():
		fade_out(fade_s)
		return
	_playlist = id
	_entries = entries
	_begin_track(0, _fade_or_default(fade_s))


## Fades to silence, then stops. The current playlist becomes "", so the same id starts
## again at track 0 next time.
func fade_out(fade_s: float = -1.0) -> void:
	var seconds := _fade_or_default(fade_s)
	_playlist = ""
	_entries = []
	_index = -1
	_trigger_at = INF
	if _cur < 0 and _out < 0:
		return
	if seconds <= 0.0:
		stop()
		return
	if _cur >= 0:
		if _out >= 0:
			_kill(_out)
		_out = _cur
		_cur = -1
	_out_from = _gain[_out]
	_fading = true
	_fade_t = 0.0
	_fade_len = seconds
	_apply_gains()


## A death: fades out over death_fade_s. Nothing happens when no playlist is playing (fade_out()
## leaves it "" at once), so every trigger of one death sequence may call this and only the
## first fades.
func death_fade() -> void:
	if _playlist == "":
		return
	fade_out(float(_config().get("death_fade_s", 1.5)))


## Stops at once.
func stop() -> void:
	for i in players.size():
		_kill(i)
	_playlist = ""
	_entries = []
	_index = -1
	_cur = -1
	_out = -1
	_clock = 0.0
	_trigger_at = INF
	_fading = false
	_fade_t = 0.0


func current_playlist() -> String:
	return _playlist


## The index of the track now playing in the playlist (the newer one during a crossfade), or -1.
func current_index() -> int:
	return _index


## Seconds into the current track.
func clock() -> float:
	return _clock


func is_crossfading() -> bool:
	return _fading


## How many players are started and not stopped.
func active_players() -> int:
	return _on.count(true)


## Moves the schedule on by `delta` seconds: crossfades progress, the next track starts at
## (length - crossfade). _process calls this with the frame time.
func advance(delta: float) -> void:
	var left := maxf(delta, 0.0)
	for event in MAX_EVENTS:
		_run_events()
		if left <= 0.0:
			return
		var step := left
		if _fading:
			step = minf(step, _fade_len - _fade_t)
		elif _cur >= 0:
			step = minf(step, _trigger_at - _clock)
		step = maxf(step, 0.0)
		if _cur >= 0:
			_clock += step
		if _fading:
			_fade_t += step
			_apply_gains()
		left -= step


## One line of what the engine and the audio buses are doing (--music-debug).
func debug_line() -> String:
	var parts: Array[String] = ["[music] list=%s idx=%d clock=%.1f auto=%s fade=%s" % [_playlist, _index, _clock, auto_advance, _fading]]
	for i in players.size():
		var p := players[i]
		parts.append("p%d{%s on=%s playing=%s pos=%.1f vol=%.1f bus=%s}" % [i, p.stream.resource_path.get_file() if p.stream != null else "-", _on[i], p.playing, p.get_playback_position() if p.playing else 0.0, p.volume_db, p.bus])
	for bus in [Settings.BUS_MASTER, Settings.BUS_MUSIC]:
		var b := AudioServer.get_bus_index(bus)
		if b < 0:
			parts.append("%s{missing}" % bus)
		else:
			parts.append("%s{#%d vol=%.1f mute=%s peak=%.1f/%.1f}" % [bus, b, AudioServer.get_bus_volume_db(b), AudioServer.is_bus_mute(b), AudioServer.get_bus_peak_volume_left_db(b, 0), AudioServer.get_bus_peak_volume_right_db(b, 0)])
	parts.append("warn=%d" % warnings)
	return " ".join(parts)


## Whether play() is skipped: only on the real headless display server (the tests run there).
## `force_skip` is for a test that wants it skipped elsewhere.
func skips_playback() -> bool:
	return skips_for(DisplayServer.get_name(), force_skip)


## The rule behind skips_playback(), for a display server name: only "headless" or an explicit flag.
static func skips_for(display_server: String, forced: bool) -> bool:
	return forced or display_server == "headless"


# ---- Inside ----

func _config() -> Dictionary:
	if not config_override.is_empty():
		return config_override
	return Content.mountain(mountain_id).get("music", {})


func _fade_or_default(fade_s: float) -> float:
	return float(_config().get("change_fade_s", 2.0)) if fade_s < 0.0 else fade_s


func _warn(message: String) -> void:
	warnings += 1
	push_warning("Music: " + message)


## The usable entries of playlist `id`, or null if there is no such playlist. A missing,
## unloadable or zero-length entry is warned about and left out.
func _load_playlist(id: String) -> Variant:
	var lists: Variant = _config().get("playlists", {})
	if not lists is Dictionary or not (lists as Dictionary).get(id) is Array:
		_warn("no playlist '%s'" % id)
		return null
	var entries: Array = []
	for entry in (lists as Dictionary)[id]:
		if not entry is Dictionary or not (entry as Dictionary).get("path") is String:
			_warn("playlist '%s' has an entry without a path" % id)
			continue
		var path: String = entry["path"]
		if not ResourceLoader.exists(path):
			_warn("'%s' does not exist (playlist '%s')" % [path, id])
			continue
		var stream := load(path) as AudioStream
		if stream == null:
			_warn("'%s' is not an audio stream (playlist '%s')" % [path, id])
			continue
		var length := stream.get_length()
		if length <= 0.0:
			_warn("'%s' has no length (playlist '%s')" % [path, id])
			continue
		var start := float((entry as Dictionary).get("start_s", 0.0))
		if start < 0.0 or start >= length:
			_warn("'%s' has a start_s of %.1f outside its %.1f s (playlist '%s'): starting at 0" % [path, start, length, id])
			start = 0.0
		entries.append({"stream": stream, "volume_db": float((entry as Dictionary).get("volume_db", 0.0)), "start_s": start, "length": length - start, "path": path})
	return entries


## Starts track `index` of the playlist on the free player, fading it in over `fade_len`
## while the current track (if any) fades out.
func _begin_track(index: int, fade_len: float) -> void:
	var entry: Dictionary = _entries[index]
	var fresh := 0
	if _cur >= 0:
		if _out >= 0:
			_kill(_out)  # a third track cannot fade at once: the older one is cut
		_out = _cur
		_out_from = _gain[_cur]
		fresh = 1 - _cur
	elif _out >= 0:  # still fading out from fade_out(): it goes on from where it is
		_out_from = _gain[_out]
		fresh = 1 - _out
	_cur = fresh
	_index = index
	_clock = 0.0
	_gain[fresh] = 0.0
	_offset[fresh] = entry["volume_db"]
	_on[fresh] = true
	var player := players[fresh]
	player.stream = entry["stream"]
	player.bus = Settings.BUS_MUSIC
	player.volume_db = SILENT_DB
	if not skips_playback():
		player.play(float(entry["start_s"]))  # an entry may skip a silent lead-in (start_s); "length" counts from there
	# The next track starts so that the crossfade ends as this one does, at most half of
	# the shorter of the two long.
	var next: Dictionary = _entries[(index + 1) % _entries.size()]
	var length: float = entry["length"]
	_next_fade = clampf(float(_config().get("crossfade_s", 4.0)), 0.0, minf(length, next["length"]) * 0.5)
	_trigger_at = length - _next_fade
	_fading = true
	_fade_t = 0.0
	_fade_len = fade_len
	_apply_gains()
	track_started.emit(_playlist, index)
	_run_events()


func _run_events() -> void:
	if _fading and _fade_t >= _fade_len - EPS:
		_finish_fade()
	if not _fading and _cur >= 0 and _clock >= _trigger_at - EPS:
		_begin_track((_index + 1) % _entries.size(), _next_fade)


func _finish_fade() -> void:
	_fading = false
	_fade_t = _fade_len
	if _cur >= 0:
		_gain[_cur] = 1.0
	if _out >= 0:
		_kill(_out)
		_out = -1
	_apply_gains()


## Equal power: the player coming in follows sin, the one going out cos, of the fade position.
func _apply_gains() -> void:
	if _fading:
		var angle := (1.0 if _fade_len <= 0.0 else clampf(_fade_t / _fade_len, 0.0, 1.0)) * PI * 0.5
		if _cur >= 0:
			_gain[_cur] = sin(angle)
		if _out >= 0:
			_gain[_out] = _out_from * cos(angle)
	for i in players.size():
		_set_volume(i)


func _set_volume(i: int) -> void:
	players[i].volume_db = SILENT_DB if _gain[i] <= 0.0 else maxf(linear_to_db(_gain[i]), SILENT_DB) + _offset[i]


func _kill(i: int) -> void:
	players[i].stop()
	_gain[i] = 0.0
	_on[i] = false
	_set_volume(i)
