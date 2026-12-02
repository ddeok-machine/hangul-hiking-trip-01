extends PanelContainer
## A speech bubble over a speaker (Prompt 9g-i; data: animals.seller.bark): a rounded white panel
## with one line of text. Its bottom-centre is the point it hangs from. Fully visible for show_s
## seconds, then it fades over fade_s and is finished (`expired()`).

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

var text := ""
var age := 0.0
var show_s := 3.0
var fade_s := 0.5
var label: Label


## `config` is animals.seller.bark.
func setup(config: Dictionary, line: String) -> void:
	name = "SpeechBubble"
	text = line
	show_s = float(config["show_s"])
	fade_s = float(config["fade_s"])
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = _color(config["color"])
	box.set_corner_radius_all(int(config["corner"]))
	box.set_border_width_all(int(config["border_px"]))
	box.border_color = _color(config["border"])
	box.set_content_margin_all(float(config["padding"]))
	add_theme_stylebox_override("panel", box)
	label = Label.new()
	label.name = "Line"
	label.text = line
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", int(config["font_size"]))
	label.add_theme_color_override("font_color", _color(config["text_color"]))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wanted := FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(config["font_size"])).x + 4.0
	label.custom_minimum_size = Vector2(minf(wanted, float(config["max_width_px"])), 0.0)
	add_child(label)


static func alpha_at(at: float, shown: float, fade: float) -> float:
	if at <= shown:
		return 1.0
	return clampf(1.0 - (at - shown) / maxf(fade, 0.001), 0.0, 1.0)


func expired() -> bool:
	return age >= show_s + fade_s


func advance(delta: float) -> void:
	age += delta
	modulate.a = alpha_at(age, show_s, fade_s)


## Hangs the bubble's bottom-centre from a screen point.
func hang_from(screen: Vector2) -> void:
	reset_size()
	position = screen - Vector2(size.x / 2.0, size.y)


static func _color(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))
