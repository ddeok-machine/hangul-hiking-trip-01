extends RefCounted
## The letter tray for a disaster word: its letters plus look-alike decoys, shuffled. Built
## from a mountain's `disaster` block. Letters come from Hangul.tiles_for (scripts/hangul.gd).

var _rng: RandomNumberGenerator
var _groups: Array = []
var _decoy_count := 0


func _init(config: Dictionary, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_groups = config.get("decoy_groups", [])
	_decoy_count = int(config.get("decoy_count", 0))


## The word's letters in order, repeats kept (이 -> ㅇ ㅣ).
func letters_of(word: Variant) -> Array[String]:
	var ko: String = word["ko"] if word is Dictionary else String(word)
	return Hangul.tiles_for(ko)


## {"letters": the word's letters in order, "decoys": decoy_count letters not in the word,
## "tiles": letters and decoys shuffled}. Decoys come from the look-alike groups of the
## word's letters first, then from the other groups.
func build(word: Variant) -> Dictionary:
	var letters := letters_of(word)
	var near: Array[String] = []
	var far: Array[String] = []
	for group in _groups:
		var related := false
		for letter in group:
			if letters.has(String(letter)):
				related = true
		for letter in group:
			var l := String(letter)
			if letters.has(l) or near.has(l) or far.has(l):
				continue
			(near if related else far).append(l)
	_shuffle(near)
	_shuffle(far)
	var decoys: Array[String] = []
	for l in near + far:
		if decoys.size() >= _decoy_count:
			break
		decoys.append(l)
	var tiles: Array[String] = []
	tiles.append_array(letters)
	tiles.append_array(decoys)
	_shuffle(tiles)
	return {"letters": letters, "decoys": decoys, "tiles": tiles}


## Fisher-Yates with the passed-in generator (Array.shuffle uses the global one).
func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap: Variant = list[i]
		list[i] = list[j]
		list[j] = swap
