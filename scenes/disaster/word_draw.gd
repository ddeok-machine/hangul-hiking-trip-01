extends RefCounted
## Draws a disaster scene's next word and counts progress toward the win. Built from a
## mountain's `disaster` block.

var _rng: RandomNumberGenerator
var _words: Array = []
var _gambles: Array = []
var _gamble_chance := 0.0
var _word_count := 1
var _to_win := {}


func _init(config: Dictionary, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_words = config.get("words", [])
	_gambles = config.get("gambles", [])
	_gamble_chance = float(config.get("gamble_chance", 0.0))
	_word_count = int(config.get("word_count", 1))
	_to_win = config.get("words_to_win", {})


## True for a gamble entry (no body part at stake).
func is_gamble(entry: Dictionary) -> bool:
	return not entry.has("part")


## The next word for `body` (a body_state.gd). With gamble_chance a random gamble, else a
## random word whose part `body` still has. Never `last_word` again (an entry or its Korean).
func next_word(body: RefCounted, last_word: Variant = null) -> Dictionary:
	var last := _ko_of(last_word)
	var gambles := _gambles.filter(func(g: Dictionary) -> bool: return String(g["ko"]) != last)
	var words := _words.filter(func(w: Dictionary) -> bool:
		return String(w["ko"]) != last and body.is_available(String(w["part"])))
	var take_gamble := _rng.randf() < _gamble_chance
	if (take_gamble or words.is_empty()) and not gambles.is_empty():
		return gambles[_rng.randi_range(0, gambles.size() - 1)]
	if words.is_empty():
		return {}
	return words[_rng.randi_range(0, words.size() - 1)]


## How many words an answer counts: a correct gamble its `count`, a correct word word_count,
## a miss 0.
func count_for(entry: Dictionary, correct: bool) -> int:
	if not correct:
		return 0
	return int(entry.get("count", _word_count))


## Words needed to win for "solo" or "coop".
func words_to_win(mode: String) -> int:
	return int(_to_win.get(mode, 0))


func is_done(count: int, mode: String) -> bool:
	return count >= words_to_win(mode)


func _ko_of(word: Variant) -> String:
	if word is Dictionary:
		return String(word.get("ko", ""))
	if word is String:
		return word
	return ""
