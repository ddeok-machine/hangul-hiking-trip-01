extends RefCounted
## Own recordings (K6b-3): a sound the game makes in code can be replaced by a file. If <dir><id><ext> exists it is used instead
## of the made one; if it does not, the made one stays and nothing is printed. `cfg` is camp.walk.threat.sfx: {dir, ext}.
## The ids of the camp: helicopter_loop, siren, bomb_fall, nuke_boom (the gun's shot has its own `shot_file` in its data).


static func path_of(id: String, cfg: Dictionary) -> String:
	return String(cfg["dir"]) + id + String(cfg["ext"])


## True if an own recording of `id` is there.
static func has(id: String, cfg: Dictionary) -> bool:
	return ResourceLoader.exists(path_of(id, cfg))


## The stream of `id`: the file when there is one, else what `made` (a Callable returning an AudioStream) builds. `loop`: a file
## plays round and round (a copy is made of it: the loaded resource is shared).
static func stream(id: String, cfg: Dictionary, made: Callable, loop := false) -> AudioStream:
	var path := path_of(id, cfg)
	if ResourceLoader.exists(path):
		var file := load(path) as AudioStream
		if file != null:
			if loop and "loop" in file:
				file = file.duplicate() as AudioStream
				file.set("loop", true)
			return file
	return made.call() as AudioStream


## True if `stream` is one of the made ones (a generated wave), not a file.
static func is_made(stream_in: AudioStream) -> bool:
	return stream_in is AudioStreamWAV
