extends RefCounted
## How long a disaster word stays up. Built from a mountain's `disaster` block.

## Final consonant clusters written with two letters (ㄳ = ㄱ + ㅅ). A double consonant
## (ㄲ ㅆ) and a compound vowel (ㅘ ㅟ) are one letter.
const TWO_LETTER_FINALS := ["ㄳ", "ㄵ", "ㄶ", "ㄺ", "ㄻ", "ㄼ", "ㄽ", "ㄾ", "ㄿ", "ㅀ", "ㅄ"]

var _rng: RandomNumberGenerator
var _syllable_seconds := {}
var _mult := {}
var _min_seconds := 0.0


func _init(config: Dictionary, rng: RandomNumberGenerator) -> void:
	_rng = rng
	var timing: Dictionary = config.get("timing", {})
	_syllable_seconds = timing.get("syllable_seconds", {})
	_mult = timing.get("difficulty_mult", {})
	_min_seconds = float(timing.get("min_seconds", 0.0))


## Letters in one syllable block, from its Unicode index (Hangul.decompose): initial + medial
## + final if any. 0 for anything that is not a syllable.
static func letter_count(syllable: String) -> int:
	var parts := Hangul.decompose(syllable)
	if parts.is_empty():
		return 0
	var final := parts[2]
	if final == "":
		return 2
	return 4 if TWO_LETTER_FINALS.has(final) else 3


## Seconds for `word` (an entry or its Korean) at `difficulty` ("easy", "so_so", "hard"): one
## value per syllable from syllable_seconds for its letter count, summed, times the
## difficulty multiplier, never below min_seconds.
func roll(word: Variant, difficulty: String) -> float:
	var ko: String = word["ko"] if word is Dictionary else String(word)
	var total := 0.0
	for ch in ko:
		var choices: Array = _syllable_seconds.get(str(letter_count(ch)), [])
		if choices.is_empty():
			continue
		total += float(choices[_rng.randi_range(0, choices.size() - 1)])
	return maxf(total * float(_mult.get(difficulty, 1.0)), _min_seconds)
