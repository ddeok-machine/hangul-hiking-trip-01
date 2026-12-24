extends RefCounted
## One traveler's lane in the disaster scene (D4): everything that belongs to one traveler and one
## word at a time, so the scene can run one lane (solo) or two (co-op) with the same code. Plain
## data, no logic: disaster.gd reads and writes it. Its first lane is also reachable through the
## scene's old single-traveler fields (word, count, tiles, ...), which solo and the older tests use.

## The traveler this lane plays ("nestor" or "fernanda") and its place: 0 = P1 (left), 1 = P2 (right).
var id := ""
var index := 0
## -1 (left of the middle) or +1: which way a right word's bomb veers off.
var side := 1.0

## "wait" (the intro), "word", "gap", "done" (reached words_to_win: safe), "cutscene" (a fatal
## word's cutscene), "slump" (a downed body going down), "downed" (lying, alive: waits for a revive)
## or "dead" (after the cutscene, for good). "ending": the partner ending runs on this standing
## traveler (D4-ii): no words, no input.
var phase := "wait"
## Seconds left in a gap, the hold after a cutscene or a slump.
var hold_left := 0.0
## Co-op: seconds left of the downed countdown (-1 = none running) and its big number over the body.
var downed_left := -1.0
var countdown_label: Label3D
## K0a: why this traveler is dead: the part key of the fatal word ("head", "neck", "belly") or
## "bleed_out" (the downed countdown ran out). "" while alive; a restart clears it.
var death_cause := ""

var body: RefCounted  ## body_state.gd
var traveler: Node3D
var body_view: Node3D
var bomb: MeshInstance3D
var cutscene: RefCounted

var count := 0
var word: Dictionary = {}
var word_seconds := 0.0
var time_left := 0.0
var letters: Array[String] = []
var tiles: Array[String] = []
var used: Array[bool] = []
var placed: Array[int] = []
var cursor := 0
var last_result := ""
var last_float := ""
var hits: Array = []
var bar_ratio := 1.0
var bomb_launches := 0
var pools: Array[MeshInstance3D] = []
var last_word: Dictionary = {}

## The actions that move this lane's tray cursor: {"left": [...], "right": [...]}, and the held
## direction repeating ({"action": "left"} or {}).
var directions: Dictionary = {}
var hold: Dictionary = {}
var hold_repeat_left := 0.0

## The bomb's flight: "arc" (on its way), "veer", "drop", "splash" or "".
var bomb_mode := ""
var bomb_from := Vector3.ZERO
var bomb_to := Vector3.ZERO
var bomb_t := 0.0
var bomb_total := 0.0
var arc_m := 0.0
var flash_left := 0.0

## The lane's half of the screen.
var panel: Control
var flash: ColorRect
var name_label: Label
var prompt: Label
var bar: Control
var bar_fill: ColorRect
var count_label: Label
var revive_bar: Control
var revive_fill: ColorRect
var note_label: Label
var slots_row: Container
var tray_row: Container
var blocks: Array[Label] = []
var slot_buttons: Array[Button] = []
var tile_buttons: Array[Button] = []
