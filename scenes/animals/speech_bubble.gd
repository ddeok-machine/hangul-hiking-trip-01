extends PanelContainer
## A speech bubble over a speaker (Prompt 9g-i; data: animals.seller.bark): a rounded white panel
## with a line of text. Its bottom-centre is the point it hangs from. Fully visible for show_s
## seconds, then it fades over fade_s and is finished (`expired()`).
##
## Prompt 9g-iii: a line is a {"ko", "en"} pair. The Korean is the main text; with `lang` "en" the
## English sits in a smaller line beneath it, with "ko" the bubble shows the Korean only. Both are
## Noto Sans KR. Long lines wrap at max_width_px, and `hang_from` keeps the bubble on the screen.

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

var text := ""
var subtitle := ""
var show_s := 3.0
var fade_s := 0.5
var age := 0.0
## The Korean line, and the English line beneath it (null when the language is "ko").
var label: Label
var sub_label: Label
var margin_px := 8.0


## `config` is animals.seller.bark; `line` a {"ko", "en"} pair; `lang` "en" or "ko" (seller.subtitle_lang).
func setup(config: Dictionary, line: Dictionary, lang := "en") -> void:
	name = "SpeechBubble"
	text = String(line["ko"])
	subtitle = String(line["en"])
	show_s = float(config["show_s"])
	fade_s = float(config["fade_s"])
	margin_px = float(config["screen_margin_px"])
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = _color(config["color"])
	box.set_corner_radius_all(int(config["corner"]))
	box.set_border_width_all(int(config["border_px"]))
	box.border_color = _color(config["border"])
	box.set_content_margin_all(float(config["padding"]))
	add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.name = "Lines"
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var size_ko := int(config["font_size"])
	var size_en := int(config["sub_font_size"])
	label = _line_label("Line", text, size_ko, _color(config["text_color"]))
	column.add_child(label)
	var wanted := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_ko).x
	if lang == "en":
		sub_label = _line_label("Subtitle", subtitle, size_en, _color(config["sub_color"]))
		column.add_child(sub_label)
		wanted = maxf(wanted, FONT.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, size_en).x)
	var width := minf(wanted + 4.0, float(config["max_width_px"]))
	label.custom_minimum_size = Vector2(width, 0.0)
	if sub_label != null:
		sub_label.custom_minimum_size = Vector2(width, 0.0)


func _line_label(label_name: String, line_text: String, font_size: int, color: Color) -> Label:
	var made := Label.new()
	made.name = label_name
	made.text = line_text
	made.add_theme_font_override("font", FONT)
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_color_override("font_color", color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func alpha_at(at: float, shown: float, fade: float) -> float:
	if at <= shown:
		return 1.0
	return clampf(1.0 - (at - shown) / maxf(fade, 0.001), 0.0, 1.0)


func expired() -> bool:
	return age >= show_s + fade_s


func advance(delta: float) -> void:
	age += delta
	modulate.a = alpha_at(age, show_s, fade_s)


## Hangs the bubble's bottom-centre from a screen point, then slides it back inside the screen
## (`area`, default the viewport) by screen_margin_px on every side.
func hang_from(screen: Vector2, area := Vector2.ZERO) -> void:
	reset_size()
	position = screen - Vector2(size.x / 2.0, size.y)
	if area == Vector2.ZERO and is_inside_tree():
		area = get_viewport_rect().size
	if area != Vector2.ZERO:
		position.x = clampf(position.x, margin_px, maxf(area.x - size.x - margin_px, margin_px))
		position.y = clampf(position.y, margin_px, maxf(area.y - size.y - margin_px, margin_px))


static func _color(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))
