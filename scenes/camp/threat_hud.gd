extends CanvasLayer
## The helicopter's screens (K6a), placeholder look; they decide nothing. The camp tells them what to show:
##   the ALERT of a player: three rows (cover the fire, put it out, keep cooking) in the very rectangle that
##   player's cooking panel has (it takes the panel's place; the panel is hidden meanwhile). A row that can't be chosen
##   is greyed with its reason after it. A press on a row is the signal `chosen(num, id)`; keys are the camp's.
##   the COUNTDOWN: one panel in the sky, in the middle of the upper picture (below the visitor's subtitle, above the
##   cooking panels). It is words and a number and a border, never colour alone.
##   the CAUGHT line: the placeholder text of a fire that was seen (K6b replaces it).
## Sizes follow the picture's height as the cooking panels' do. Data: camp.walk.threat (alert, countdown, caught) and
## camp.cook.panel (the rectangle, the colours, the sizes).

signal chosen(num: int, id: String)

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

var alerts: Dictionary = {}  ## player number -> {panel, column, buttons, hint, title, sig}
var countdown_panel: Panel
var countdown_label: Label
var caught_label: Label

var _cfg: Dictionary
var _cook: Dictionary
var _area: Callable  ## (num) -> Rect2: the rectangle of that player's cooking panel
var _count_layer: CanvasLayer
var _caught_layer: CanvasLayer


## `threat_cfg` is camp.walk.threat, `cook_cfg` camp.cook, `area_fn` gives the rectangle of a player's cooking panel.
func setup(threat_cfg: Dictionary, cook_cfg: Dictionary, area_fn: Callable) -> void:
	name = "ThreatHud"
	_cfg = threat_cfg
	_cook = cook_cfg
	_area = area_fn
	layer = int(threat_cfg["alert"]["layer"])
	var c: Dictionary = threat_cfg["countdown"]
	_count_layer = CanvasLayer.new()
	_count_layer.name = "Countdown"
	_count_layer.layer = int(c["layer"])
	add_child(_count_layer)
	countdown_panel = Panel.new()
	countdown_panel.name = "Panel"
	countdown_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = _color4(c["bg"])
	style.set_corner_radius_all(8)
	style.set_border_width_all(int(c["border_px"]))
	style.border_color = _color3(c["border"])
	countdown_panel.add_theme_stylebox_override("panel", style)
	countdown_panel.visible = false
	_count_layer.add_child(countdown_panel)
	countdown_label = Label.new()
	countdown_label.name = "Text"
	countdown_label.add_theme_font_override("font", FONT)
	countdown_label.add_theme_color_override("font_color", _color3(c["text"]))
	countdown_label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	countdown_label.add_theme_constant_override("outline_size", 6)
	countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	countdown_panel.add_child(countdown_label)
	var k: Dictionary = threat_cfg["caught"]
	_caught_layer = CanvasLayer.new()
	_caught_layer.name = "Caught"
	_caught_layer.layer = int(k["layer"])
	add_child(_caught_layer)
	caught_label = Label.new()
	caught_label.name = "Text"
	caught_label.add_theme_font_override("font", FONT)
	caught_label.add_theme_color_override("font_color", _color3(k["color"]))
	caught_label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	caught_label.add_theme_constant_override("outline_size", 10)
	caught_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caught_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caught_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caught_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caught_label.visible = false
	_caught_layer.add_child(caught_label)


## `state`: {alerts: {num: {rows: [{id, text, ok, reason}], cursor, title, hint}}, countdown: {shown, text}}.
func refresh(state: Dictionary) -> void:
	var shown: Dictionary = state.get("alerts", {})
	for num in alerts:
		(alerts[num]["panel"] as Panel).visible = shown.has(num)
	for num in shown:
		_refresh_alert(int(num), shown[num])
	var count: Dictionary = state.get("countdown", {})
	var show_count := bool(count.get("shown", false))
	countdown_panel.visible = show_count
	if show_count:
		var size := _screen()
		var c: Dictionary = _cfg["countdown"]
		var rect := Rect2(float(c["left"]) * size.x, float(c["top"]) * size.y, (float(c["right"]) - float(c["left"])) * size.x, (float(c["bottom"]) - float(c["top"])) * size.y)
		countdown_panel.position = rect.position
		countdown_panel.size = rect.size
		countdown_label.add_theme_font_size_override("font_size", maxi(int(round(float(c["size"]) * _scale_of(c))), 6))
		countdown_label.text = String(count.get("text", ""))


func show_caught(text: String, shown: bool) -> void:
	caught_label.text = text
	caught_label.visible = shown
	if shown:
		var k: Dictionary = _cfg["caught"]
		caught_label.add_theme_font_size_override("font_size", maxi(int(round(float(k["font_size"]) * _scale_of(_cook["panel"]))), 6))


# ---- The alert ----

func _refresh_alert(num: int, entry: Dictionary) -> void:
	var rows: Array = entry["rows"]
	var size := _screen()
	var sig := str([rows, size, entry["title"]])
	if not alerts.has(num):
		var fresh := Panel.new()
		fresh.name = "Alert%d" % num
		fresh.mouse_filter = Control.MOUSE_FILTER_STOP
		fresh.clip_contents = true
		var style := StyleBoxFlat.new()
		style.bg_color = _color4(_cook["panel"]["bg"])
		style.set_corner_radius_all(8)
		fresh.add_theme_stylebox_override("panel", style)
		add_child(fresh)
		alerts[num] = {"panel": fresh, "column": null, "buttons": {}, "hint": null, "title": null, "sig": ""}
	var record: Dictionary = alerts[num]
	var panel: Panel = record["panel"]
	var rect: Rect2 = _area.call(num)
	panel.position = rect.position
	panel.size = rect.size
	panel.visible = true
	var scale := _scale_of(_cook["panel"])
	if String(record["sig"]) != sig:
		record["sig"] = sig
		_rebuild(num, record, rows, String(entry["title"]), scale)
	var buttons: Dictionary = record["buttons"]
	var cursor := int(entry["cursor"])
	for i in rows.size():
		_style_row(buttons[String(rows[i]["id"])], i == cursor, bool(rows[i]["ok"]))
	(record["hint"] as Label).text = String(entry["hint"])


func _rebuild(num: int, record: Dictionary, rows: Array, title: String, scale: float) -> void:
	var panel: Panel = record["panel"]
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var p: Dictionary = _cook["panel"]
	var a: Dictionary = _cfg["alert"]
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, _px(8.0, scale))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", _px(4.0, scale))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var heading := _label(int(a["title_size"]), _color3(p["select"]), scale)
	heading.name = "Title"
	heading.text = title
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)
	var buttons := {}
	for row in rows:
		var text := String(row["text"])
		if not bool(row["ok"]) and String(row["reason"]) != "":
			text += "  " + String(row["reason"])
		var b := Button.new()
		b.name = "alert_%s" % row["id"]
		b.text = text
		b.add_theme_font_override("font", FONT)
		b.add_theme_font_size_override("font_size", _px(float(a["row_size"]), scale))
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not bool(row["ok"])
		if bool(row["ok"]):
			var id := String(row["id"])
			b.pressed.connect(func() -> void: chosen.emit(num, id))
		else:
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(b)
		buttons[String(row["id"])] = b
	var hint := _label(int(a["hint_size"]), _color3(p["grey"]), scale)
	hint.name = "Hint"
	column.add_child(hint)
	record["column"] = column
	record["buttons"] = buttons
	record["hint"] = hint
	record["title"] = heading


func _style_row(b: Button, selected: bool, ok: bool) -> void:
	var p: Dictionary = _cook["panel"]
	var color := _color3(p["text"]) if ok else _color3(p["grey"])
	for state_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(state_name, color)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 1.0, 1.0, 0.08 if selected else 0.0)
	box.set_border_width_all(2 if selected else 0)
	box.border_color = _color3(p["select"])
	box.set_corner_radius_all(4)
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(style_name, box)


# ---- Asking ----

func alert_shown(num: int) -> bool:
	return alerts.has(num) and (alerts[num]["panel"] as Panel).visible


## The rectangle (pixels of the screen) player `num`'s alert fills.
func alert_rect(num: int) -> Rect2:
	if not alerts.has(num):
		return Rect2()
	var panel: Panel = alerts[num]["panel"]
	return Rect2(panel.position, panel.size)


## The smallest size the alert's content needs (it must fit inside alert_rect()).
func alert_min_size(num: int) -> Vector2:
	if not alerts.has(num) or alerts[num]["column"] == null:
		return Vector2.ZERO
	return (alerts[num]["column"] as VBoxContainer).get_combined_minimum_size()


func alert_button(num: int, id: String) -> Button:
	return (alerts[num]["buttons"] as Dictionary).get(id) if alerts.has(num) else null


func countdown_shown() -> bool:
	return countdown_panel.visible


func countdown_rect() -> Rect2:
	return Rect2(countdown_panel.position, countdown_panel.size)


func countdown_text() -> String:
	return countdown_label.text


## The smallest size the countdown's text needs (it must fit inside countdown_rect()).
func countdown_min_size() -> Vector2:
	return countdown_label.get_minimum_size()


func caught_shown() -> bool:
	return caught_label.visible


# ---- Inside ----

func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func _scale_of(block: Dictionary) -> float:
	return clampf(_screen().y / float(block.get("ref_height", 720.0)), float(block.get("min_scale", 0.6)), float(block.get("max_scale", 1.6)))


func _px(base: float, scale: float) -> int:
	return maxi(int(round(base * scale)), 6)


func _label(size: int, color: Color, scale: float) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", _px(float(size), scale))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _color3(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))


static func _color4(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]), float(channels[3]))
