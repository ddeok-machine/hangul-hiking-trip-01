extends CanvasLayer
## The visitor's subtitle and its small skip hint (K4b; data: camp.walk.visitor.subtitle): one line of
## stage direction at a time in the upper part of the picture, well clear of the cooking panels, which fill
## the lower half. Both are labels in one column, so the hint sits under the subtitle. Sizes follow the
## picture's height as the cooking panels' do.

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

var column: VBoxContainer
var subtitle: Label
var hint: Label

var _cfg: Dictionary
var _scale := -1.0


## `cfg` is camp.walk.visitor.subtitle.
func setup(cfg: Dictionary) -> void:
	name = "VisitorTexts"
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
	subtitle = _label("Subtitle", _color(cfg["color"]))
	hint = _label("Hint", _color(cfg["hint_color"]))
	column.add_child(subtitle)
	column.add_child(hint)
	subtitle.visible = false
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


## The texts now ("" hides that one) and the sizes for a picture `size` pixels big.
func show_texts(subtitle_text: String, hint_text: String, size: Vector2) -> void:
	_fit(size)
	subtitle.text = subtitle_text
	subtitle.visible = subtitle_text != ""
	hint.text = hint_text
	hint.visible = hint_text != ""


func _fit(size: Vector2) -> void:
	var factor := clampf(size.y / float(_cfg["ref_height"]), float(_cfg["min_scale"]), float(_cfg["max_scale"]))
	column.offset_top = size.y * float(_cfg["top"])
	if absf(factor - _scale) < 0.001:
		return
	_scale = factor
	subtitle.add_theme_font_size_override("font_size", maxi(int(round(float(_cfg["font_size"]) * factor)), 8))
	hint.add_theme_font_size_override("font_size", maxi(int(round(float(_cfg["hint_size"]) * factor)), 8))


## The screen rect of the subtitle ({} none: an empty Rect2 while it is hidden).
func subtitle_rect() -> Rect2:
	return subtitle.get_global_rect() if subtitle.visible else Rect2()


func hint_rect() -> Rect2:
	return hint.get_global_rect() if hint.visible else Rect2()


static func _color(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))
