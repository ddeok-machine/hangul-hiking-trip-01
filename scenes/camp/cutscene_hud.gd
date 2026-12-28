extends CanvasLayer
## The spoken line of a cutscene and its small skip hint (K6b-1; data: camp.walk.threat.cutscene.subtitle): the Korean
## on top and, when the language is English, the English under it, in the upper part of the picture (clear of the hearts,
## above where the cooking panels are). The three labels sit in one column, so the hint is under the line. Sizes follow the
## picture's height as the cooking panels' do. It decides nothing.

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

var column: VBoxContainer
var korean: Label
var english: Label
var hint: Label

var _cfg: Dictionary
var _scale := -1.0


## `cfg` is camp.walk.threat.cutscene.subtitle.
func setup(cfg: Dictionary) -> void:
	name = "CutsceneTexts"
	_cfg = cfg
	layer = int(cfg["layer"])
	column = VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.anchor_left = float(cfg["left"])
	column.anchor_right = float(cfg["right"])
	column.anchor_top = 0.0
	column.anchor_bottom = 0.0
	column.offset_left = 0.0
	column.offset_right = 0.0
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	korean = _label("Korean", _color(cfg["ko_color"]))
	english = _label("English", _color(cfg["en_color"]))
	hint = _label("Hint", _color(cfg["hint_color"]))
	column.add_child(korean)
	column.add_child(english)
	column.add_child(hint)
	korean.visible = false
	english.visible = false
	hint.visible = false


func _label(label_name: String, color: Color) -> Label:
	var label := Label.new()
	label.name = label_name
	label.add_theme_font_override("font", FONT)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## The texts now ("" hides that one) for a picture `size` pixels big.
func show_line(ko: String, en: String, hint_text: String, size: Vector2) -> void:
	_fit(size)
	korean.text = ko
	korean.visible = ko != ""
	english.text = en
	english.visible = en != ""
	hint.text = hint_text
	hint.visible = hint_text != ""


## The part of the picture the texts may fill, for a picture `size` pixels big.
func area(size: Vector2) -> Rect2:
	return Rect2(float(_cfg["left"]) * size.x, float(_cfg["top"]) * size.y, (float(_cfg["right"]) - float(_cfg["left"])) * size.x, (float(_cfg["bottom"]) - float(_cfg["top"])) * size.y)


func _fit(size: Vector2) -> void:
	var factor := clampf(size.y / float(_cfg["ref_height"]), float(_cfg["min_scale"]), float(_cfg["max_scale"]))
	column.offset_top = size.y * float(_cfg["top"])
	if absf(factor - _scale) < 0.001:
		return
	_scale = factor
	korean.add_theme_font_size_override("font_size", maxi(int(round(float(_cfg["ko_size"]) * factor)), 8))
	english.add_theme_font_size_override("font_size", maxi(int(round(float(_cfg["en_size"]) * factor)), 8))
	hint.add_theme_font_size_override("font_size", maxi(int(round(float(_cfg["hint_size"]) * factor)), 8))


## The screen rect of the line (Korean and English together; an empty Rect2 while none shows).
func line_rect() -> Rect2:
	var rect := Rect2()
	for label in [korean, english]:
		if label.visible:
			rect = label.get_global_rect() if rect.size == Vector2.ZERO else rect.merge(label.get_global_rect())
	return rect


func korean_rect() -> Rect2:
	return korean.get_global_rect() if korean.visible else Rect2()


func english_rect() -> Rect2:
	return english.get_global_rect() if english.visible else Rect2()


func hint_rect() -> Rect2:
	return hint.get_global_rect() if hint.visible else Rect2()


static func _color(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))
