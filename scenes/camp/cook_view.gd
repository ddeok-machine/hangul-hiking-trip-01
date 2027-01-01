extends CanvasLayer
## One player's cooking panel (placeholder look). It shows what its station (cook_station.gd) says
## and passes clicks and drags back to it; it decides nothing. The panel keeps to its player's half
## of the screen (cook.panel.half) and to the lower half, so the sky above stays visible. Sizes
## are for cook.panel.ref_height and scale with the screen's height. Texts, colours and numbers
## are the camp's `cook` block.

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

var station  ## CookStation
var panel: Panel
var buttons: Dictionary = {}  ## name -> Button (recipe_0.., item_0.., grate, done, cancel, stone, turn_left, turn_right, choice_0.., offer_eat, offer_keep, who_<id>, who_cancel)
## K6a: the helicopter's alert takes this player's half of the screen: the panel stays hidden while it is up (the dish
## behind it goes on).
var yielded := false
var gauge_bar: GaugeBar = null
var stir_pad: StirPad = null
var title_label: Label
var controls_label: Label
var message_label: Label
var hint_label: Label
var cue_label: Label
var counter_label: Label

var _cfg: Dictionary
var _names: Callable
var _device: Callable  ## () -> InputPrompts.DEVICE_* of this player's last input
var _column: VBoxContainer
var _body: Control
var _sig := ""
var _scale := 1.0
var _font_sizes := {}


func setup(cook_station, cook_cfg: Dictionary, name_fn: Callable, device_fn: Callable) -> void:
	station = cook_station
	_cfg = cook_cfg
	_names = name_fn
	_device = device_fn
	name = "CookView%d" % station.num
	layer = int(_cfg["panel"]["layer"])
	panel = Panel.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.clip_contents = true
	var style := StyleBoxFlat.new()
	style.bg_color = _color4(_cfg["panel"]["bg"])
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	panel.visible = false
	station.changed.connect(func() -> void: _sig = "")


## The rectangle (pixels of the screen) the panel keeps to: this player's half, in the lower half.
func area() -> Rect2:
	var size := _screen()
	var p: Dictionary = _cfg["panel"]
	var half: Array = p["half"][station.num - 1]
	var margin := float(p["margin"])
	var x0 := (float(half[0]) + margin) * size.x
	var x1 := (float(half[1]) - margin) * size.x
	var y0 := float(p["top"]) * size.y
	var y1 := float(p["bottom"]) * size.y
	return Rect2(x0, y0, x1 - x0, y1 - y0)


func is_shown() -> bool:
	return panel != null and panel.visible


## Brings the panel up to date with the station (call every frame, and after input).
func refresh() -> void:
	if panel == null:
		return
	panel.visible = station.is_open() and not station.suspended and not yielded
	if not panel.visible:
		_sig = ""
		return
	var rect := area()
	panel.position = rect.position
	panel.size = rect.size
	var signature := _signature()
	if signature != _sig:
		_sig = signature
		_rebuild()
	_update_dynamic()


## The smallest size the content needs (it must fit inside area()).
func content_min_size() -> Vector2:
	return _column.get_combined_minimum_size() if _column != null else Vector2.ZERO


# ---- Building ----

func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func _signature() -> String:
	var parts: Array = [station.state, station.recipe_id, _screen(), station.choosing]
	if station.state == "done":
		parts.append(station.offer_item)
	elif station.state == "who":
		parts.append(station.who_list)
	elif station.state == "part":
		parts.append(station.part_rows)
		parts.append(station.part_blocked)
	elif station.state == "list":
		var feed: Dictionary = station.feed_info()
		parts.append("feed%s" % bool(feed.get("show", false)))
		var sleep: Dictionary = station.sleep_info()
		parts.append("sleep%s%s%s" % [bool(sleep.get("show", false)), bool(sleep.get("ok", false)), String(sleep.get("reason", ""))])
		for row in station.threat_rows():
			parts.append("threat_%s%s" % [row["id"], row["ok"]])
		for entry in station.recipes():
			parts.append("%s%s%s" % [entry["id"], entry["ok"], entry["unfinished"]])
	elif station.is_cooking():
		parts.append(station.run.step_index)
		parts.append(station.run.phase)
		parts.append(station.gauge_type)
		if station.run.phase == "items":
			parts.append(station.add_items())
		if station.choosing:
			parts.append(station.options())
	return str(parts)


func _px(base: float) -> int:
	return maxi(int(round(base * _scale)), 6)


func _rebuild() -> void:
	var p: Dictionary = _cfg["panel"]
	_scale = clampf(_screen().y / float(p["ref_height"]), float(p["min_scale"]), float(p["max_scale"]))
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	buttons.clear()
	gauge_bar = null
	stir_pad = null
	counter_label = null
	cue_label = null
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, _px(8.0))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", _px(4.0))
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(header)
	title_label = _label(int(p["title_size"]), _color3(p["text"]))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var close := _button("✕", "cancel", int(p["row_size"]))
	close.pressed.connect(func() -> void: _act("cancel"))
	header.add_child(close)
	controls_label = _label(int(p["hint_size"]), _color3(p["text"]))
	controls_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(controls_label)
	_body = VBoxContainer.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(_body)
	message_label = _label(int(p["row_size"]), _color3(p["select"]))
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(message_label)
	hint_label = _label(int(p["hint_size"]), _color3(p["grey"]))
	_column.add_child(hint_label)
	if station.state == "list":
		_build_list()
	elif station.state == "done":
		_build_offer()
	elif station.state == "who":
		_build_who()
	elif station.state == "part":
		_build_part()
	elif station.is_cooking():
		_build_step()


func _build_list() -> void:
	var hiding: Array = station.threat_rows()
	for i in hiding.size():  # (K6a: the helicopter's hiding choices, above everything else)
		var row_b := _button(String(hiding[i]["text"]), "threat_%s" % hiding[i]["id"], int(_cfg["panel"]["row_size"]))
		var row_index: int = i
		row_b.pressed.connect(func() -> void:
			station.on_threat = row_index
			_act("interact"))
		_body.add_child(row_b)
	if bool(station.feed_info().get("show", false)):
		var feed := _button(String(_cfg["feed"]["row"]), "feed", int(_cfg["panel"]["row_size"]))
		feed.pressed.connect(func() -> void:
			station.on_feed = true
			_act("interact"))
		_body.add_child(feed)
	var grid := GridContainer.new()
	grid.columns = int(_cfg["columns"])
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", _px(8.0))
	grid.add_theme_constant_override("v_separation", _px(2.0))
	_body.add_child(grid)
	var list: Array = station.recipes()
	for i in list.size():
		var b := _button(String(list[i]["name"]), "recipe_%d" % i, int(_cfg["panel"]["row_size"]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("ok", bool(list[i]["ok"]))
		if bool(list[i]["unfinished"]):  # a part of the recipe is still unknown: a "?" at the row's end
			var mark := Label.new()
			mark.name = "Mark"
			mark.text = String(_cfg["texts"]["unknown_mark"])
			mark.add_theme_font_override("font", FONT)
			mark.add_theme_font_size_override("font_size", _px(float(_cfg["panel"]["row_size"])))
			mark.add_theme_color_override("font_color", _color3(_cfg["panel"]["select"]))
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
			mark.offset_left = -_px(30.0)
			mark.offset_right = -_px(8.0)
			b.add_child(mark)
		var index: int = i
		b.pressed.connect(func() -> void:
			station.cursor = index
			_act("interact"))
		grid.add_child(b)
	if list.is_empty():
		var none := _label(int(_cfg["panel"]["row_size"]), _color3(_cfg["panel"]["grey"]))
		none.name = "NoRecipes"
		none.text = String(_cfg["texts"]["no_recipes"])
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(none)
	var sleep: Dictionary = station.sleep_info()
	if bool(sleep.get("show", false)):  # (K7: the last row)
		var sleep_text := String(_cfg["sleep"]["row"])
		if not bool(sleep["ok"]):
			sleep_text += "  " + String(sleep["reason"])
		var sleep_b := _button(sleep_text, "sleep", int(_cfg["panel"]["row_size"]))
		sleep_b.pressed.connect(func() -> void:
			station.on_sleep = true
			station.on_feed = false
			station.on_threat = -1
			_act("interact"))
		_body.add_child(sleep_b)


## K5a: the finished dish asks "Eat now" or "Keep".
func _build_offer() -> void:
	var eat_cfg: Dictionary = _cfg["eat"]
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(row)
	var eat := _button(String(eat_cfg["offer_eat"]), "offer_eat", int(_cfg["panel"]["row_size"]))
	eat.pressed.connect(func() -> void:
		station.offer_cursor = 0
		_act("interact"))
	row.add_child(eat)
	var keep := _button(String(eat_cfg["offer_keep"]), "offer_keep", int(_cfg["panel"]["row_size"]))
	keep.pressed.connect(func() -> void:
		station.offer_cursor = 1
		_act("interact"))
	row.add_child(keep)


## K5a: "Who eats?": the travelers (the player's own first), then Cancel.
func _build_who() -> void:
	var size := int(_cfg["panel"]["row_size"])
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(column)
	for i in station.who_list.size():
		var who: String = station.who_list[i]
		var b := _button(station.who_label(who), "who_%s" % who, size)
		var index: int = i
		b.pressed.connect(func() -> void:
			station.who_cursor = index
			_act("interact"))
		column.add_child(b)
	var cancel := _button(String(_cfg["eat"]["who_cancel"]), "who_cancel", size)
	cancel.pressed.connect(func() -> void:
		station.who_cursor = station.who_list.size()
		_act("interact"))
	column.add_child(cancel)


## K5b: "Which part?": a row for every part that can grow back ("손 (left)"), the ones that must wait greyed with
## their reason ("손 (left)  needs 팔"; not to be chosen), then Cancel.
func _build_part() -> void:
	var size := int(_cfg["panel"]["row_size"])
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(column)
	for i in station.part_rows.size():
		var b := _button(String(station.part_rows[i]["label"]), "part_%d" % i, size)
		var index: int = i
		b.pressed.connect(func() -> void:
			station.part_cursor = index
			_act("interact"))
		column.add_child(b)
	for i in station.part_blocked.size():
		var entry: Dictionary = station.part_blocked[i]
		var grey := _button("%s  %s" % [entry["label"], entry["reason"]], "blocked_%d" % i, size)
		grey.disabled = true
		grey.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(grey)
		_style_row(grey, false, false)
	var cancel := _button(String(_cfg["eat"]["part_cancel"]), "part_cancel", size)
	cancel.pressed.connect(func() -> void:
		station.part_cursor = station.part_rows.size()
		_act("interact"))
	column.add_child(cancel)


func _build_step() -> void:
	var run = station.run
	if station.choosing:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.add_child(row)
		var options: Array = station.options()
		for i in options.size():
			var step_def: Dictionary = _cfg["steps"][options[i]]
			var b := _button("%s %s" % [step_def["ko"], step_def["en"]], "choice_%d" % i, int(_cfg["panel"]["row_size"]))
			var index: int = i
			b.pressed.connect(func() -> void:
				station.choice_index = index
				_act("interact"))
			row.add_child(b)
		return
	match run.phase:
		"items":
			var grid := GridContainer.new()
			grid.columns = int(_cfg["columns"])
			grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_body.add_child(grid)
			var items: Array = station.add_items()
			for i in items.size():
				var b := _button(String(_names.call(items[i])), "item_%d" % i, int(_cfg["panel"]["row_size"]))
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var index: int = i
				b.pressed.connect(func() -> void:
					station.item_cursor = index
					_act("interact"))
				grid.add_child(b)
		"ready":
			var tap := _button("", "grate", int(_cfg["panel"]["row_size"]))
			tap.pressed.connect(func() -> void: _act("interact"))
			_body.add_child(tap)
			counter_label = _label(int(_cfg["panel"]["hint_size"]), _color3(_cfg["panel"]["text"]))
			_body.add_child(counter_label)
		"gauge":
			_build_gauge_step()


func _build_gauge_step() -> void:
	var bar := GaugeBar.new()
	bar.custom_minimum_size = Vector2(0.0, float(_cfg["panel"]["gauge_height"]) * _scale)
	bar.setup(_cfg["gauge"], FONT, _px(float(_cfg["panel"]["hint_size"]) - 3.0))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(bar)
	gauge_bar = bar
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(row)
	var size := int(_cfg["panel"]["row_size"])
	if station.gauge_type == "steep":
		var stone := _button("Stone", "stone", size)
		stone.pressed.connect(func() -> void: _act("interact"))
		row.add_child(stone)
		counter_label = _label(int(_cfg["panel"]["hint_size"]), _color3(_cfg["panel"]["text"]))
		row.add_child(counter_label)
	elif station.gauge_type == "roast":
		var left := _button("◀ Turn", "turn_left", size)
		left.pressed.connect(func() -> void: station.turn("left"))
		row.add_child(left)
		var right := _button("Turn ▶", "turn_right", size)
		right.pressed.connect(func() -> void: station.turn("right"))
		row.add_child(right)
		cue_label = _label(size, _color3(_cfg["panel"]["select"]))
		row.add_child(cue_label)
	elif station.gauge_type == "stir":
		var pad := StirPad.new()
		pad.custom_minimum_size = Vector2(float(_px(60.0)), float(_px(60.0)))
		pad.mouse_filter = Control.MOUSE_FILTER_STOP
		pad.station = station
		pad.font = FONT
		row.add_child(pad)
		stir_pad = pad
	var done := _button("Take off", "done", size)
	done.pressed.connect(func() -> void: _act("done"))
	row.add_child(done)


func _act(verb: String) -> void:
	station.handle(verb)
	refresh()


func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", _px(float(size)))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, key: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", _px(float(size)))
	b.focus_mode = Control.FOCUS_NONE
	b.name = key
	buttons[key] = b
	return b


# ---- Keeping up ----

func _update_dynamic() -> void:
	var p: Dictionary = _cfg["panel"]
	var texts: Dictionary = _cfg["texts"]
	if station.state == "done":
		title_label.text = "%s — %s" % [station.offer_name(), String(_cfg["eat"]["offer_title"])]
		controls_label.visible = true
		controls_label.text = String(texts["result"][String(station.result.get("status", "full"))])
		hint_label.text = _filled(String(_cfg["eat"]["hint_offer"]))
		_style_row(buttons.get("offer_eat"), station.offer_cursor == 0, true)
		_style_row(buttons.get("offer_keep"), station.offer_cursor == 1, true)
	elif station.state == "who":
		title_label.text = "%s — %s" % [station.offer_name(), String(_cfg["eat"]["who_title"])]
		controls_label.text = ""
		controls_label.visible = false
		hint_label.text = _filled(String(_cfg["eat"]["hint_who"]))
		for i in station.who_list.size():
			_style_row(buttons.get("who_%s" % station.who_list[i]), i == station.who_cursor, true)
		_style_row(buttons.get("who_cancel"), station.who_cursor == station.who_list.size(), true)
	elif station.state == "part":
		title_label.text = "%s — %s" % [station.offer_name(), String(_cfg["eat"]["part_title"])]
		controls_label.text = ""
		controls_label.visible = false
		hint_label.text = _filled(String(_cfg["eat"]["hint_part"]))
		for i in station.part_rows.size():
			_style_row(buttons.get("part_%d" % i), i == station.part_cursor, true)
		_style_row(buttons.get("part_cancel"), station.part_cursor == station.part_rows.size(), true)
	elif station.state == "list":
		title_label.text = String(texts["list_title"])
		controls_label.text = ""
		controls_label.visible = false
		hint_label.text = _filled(String(texts["hint_list"]))
		var list: Array = station.recipes()
		var hiding: Array = station.threat_rows()
		for i in hiding.size():
			_style_row(buttons.get("threat_%s" % hiding[i]["id"]), i == station.on_threat, bool(hiding[i]["ok"]))
		if buttons.has("feed"):
			_style_row(buttons["feed"], station.on_feed, bool(station.feed_info().get("ok", false)))
		if buttons.has("sleep"):
			_style_row(buttons["sleep"], station.on_sleep, bool(station.sleep_info().get("ok", false)))
		for i in list.size():
			_style_row(buttons.get("recipe_%d" % i), i == station.cursor and not station.on_feed and station.on_threat < 0 and not station.on_sleep, bool(list[i]["ok"]))
	elif station.is_cooking():
		var recipe_name: String = station.recipe_name()
		title_label.text = "%s — %s" % [recipe_name, station.title()] if station.title() != "" else recipe_name
		controls_label.visible = true
		controls_label.text = _filled(station.controls_line())
		hint_label.text = _filled(String(texts["hint_cooking"]))
		if station.run.phase == "items":
			for i in station.add_items().size():
				_style_row(buttons.get("item_%d" % i), i == station.item_cursor, true)
		if station.choosing:
			for i in station.options().size():
				_style_row(buttons.get("choice_%d" % i), i == station.choice_index, true)
		if buttons.has("grate"):
			(buttons["grate"] as Button).text = String(texts["taps_label"]).replace("{n}", str(station.taps)).replace("{max}", str(_cfg["grate_taps"]))
		if counter_label != null and station.gauge_type == "steep":
			counter_label.text = String(texts["stones_label"]).replace("{n}", str(station.stones_in_water())).replace("{max}", str(_cfg["stone"]["max_stones"]))
		if counter_label != null and buttons.has("grate"):
			counter_label.text = ""
		if cue_label != null:
			cue_label.text = String(_cfg["roast"]["cue_text"]) if station.cue == "shown" else (String(_cfg["roast"]["hit_text"]) if station.cue == "hit" else (String(_cfg["roast"]["missed_text"]) if station.cue == "missed" else ""))
		if gauge_bar != null:
			gauge_bar.view = station.gauge_view()
			gauge_bar.queue_redraw()
		if stir_pad != null:
			stir_pad.queue_redraw()
	var shown: String = station.message
	if shown == "" and station.state == "list":
		shown = station.sleep_line()  # (K7: "<name> wants to sleep.")
	message_label.text = shown
	message_label.visible = shown != ""


func _style_row(b: Button, selected: bool, ok: bool) -> void:
	if b == null:
		return
	var p: Dictionary = _cfg["panel"]
	var color := _color3(p["text"]) if ok else _color3(p["grey"])
	for state_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state_name, color)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 1.0, 1.0, 0.08 if selected else 0.0)
	box.set_border_width_all(2 if selected else 0)
	box.border_color = _color3(p["select"])
	box.set_corner_radius_all(4)
	for style_name in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(style_name, box)


## `text` with this player's own action names and the control names of their device.
func _filled(text: String) -> String:
	var actions: Dictionary = _cfg["actions"][str(station.num)]
	for token in actions:
		text = text.replace("{%s}" % token, "{%s}" % actions[token])
	return InputPrompts.fill(text, int(_device.call()))


static func _color3(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]))


static func _color4(channels: Array) -> Color:
	return Color(float(channels[0]), float(channels[1]), float(channels[2]), float(channels[3]))


# ---- The gauge ----

## The bar: zones side by side (a colour AND a pattern AND a label each, so it reads without
## colour) and a marker on the seconds cooked so far.
class GaugeBar extends Control:
	var view: Dictionary = {}
	var _cfg: Dictionary
	var _font: Font
	var _size := 14

	func setup(cfg: Dictionary, font: Font, font_size: int) -> void:
		_cfg = cfg
		_font = font
		_size = font_size

	func _draw() -> void:
		if view.is_empty():
			return
		var w := size.x
		var h := size.y
		var top := float(view["max"])
		for zone in view["zones"]:
			var state := String(zone["state"])
			var x0 := w * float(zone["from"]) / top
			var x1 := w * float(zone["to"]) / top
			var rect := Rect2(x0, 0.0, x1 - x0, h)
			var channels: Array = _cfg["colors"][state]
			var color := Color(float(channels[0]), float(channels[1]), float(channels[2]))
			draw_rect(rect, color)
			_pattern(String(_cfg["patterns"][state]), rect, color)
			draw_rect(rect, Color(0.0, 0.0, 0.0, 0.9), false, 2.0)
			var label := String(_cfg["labels"][state])
			var at := Vector2(x0 + 4.0, h * 0.5 + float(_size) * 0.35)
			draw_string(_font, at + Vector2(1.0, 1.0), label, HORIZONTAL_ALIGNMENT_LEFT, x1 - x0 - 6.0, _size, Color.BLACK)
			draw_string(_font, at, label, HORIZONTAL_ALIGNMENT_LEFT, x1 - x0 - 6.0, _size, Color.WHITE)
		var mx := w * float(view["marker"])
		var marker: Array = _cfg["marker_color"]
		var mc := Color(float(marker[0]), float(marker[1]), float(marker[2]))
		draw_line(Vector2(mx, 0.0), Vector2(mx, h), Color.BLACK, 6.0)
		draw_line(Vector2(mx, 0.0), Vector2(mx, h), mc, 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 6.0, 0.0), Vector2(mx + 6.0, 0.0), Vector2(mx, 9.0)]), mc)

	func _pattern(kind: String, rect: Rect2, base: Color) -> void:
		var ink := base.darkened(0.45)
		match kind:
			"dots":
				var x := rect.position.x + 6.0
				while x < rect.end.x - 2.0:
					var y := 6.0
					while y < rect.size.y - 2.0:
						draw_circle(Vector2(x, y), 1.6, ink)
						y += 9.0
					x += 9.0
			"hatch", "cross":
				var x := rect.position.x - rect.size.y
				while x < rect.end.x:
					var a := Vector2(maxf(x, rect.position.x), 0.0 + maxf(rect.position.x - x, 0.0))
					var b := Vector2(minf(x + rect.size.y, rect.end.x), rect.size.y - maxf(x + rect.size.y - rect.end.x, 0.0))
					draw_line(a, b, ink, 1.5)
					if kind == "cross":
						draw_line(Vector2(a.x, rect.size.y - a.y), Vector2(b.x, rect.size.y - b.y), ink, 1.5)
					x += 8.0


## The stirring area of the mouse: a drag round its middle stirs.
class StirPad extends Control:
	var station
	var font: Font
	var _dragging := false

	func _draw() -> void:
		var middle := size * 0.5
		var radius := minf(size.x, size.y) * 0.45
		draw_arc(middle, radius, 0.0, TAU, 32, Color(1.0, 0.9, 0.6), 2.0)
		var labels := ["W", "D", "S", "A"]
		var spots := [Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0)]
		for i in 4:
			draw_string(font, middle + spots[i] * radius * 0.62 - Vector2(5.0, -5.0), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(1.0, 1.0, 1.0, 0.9) if station != null and station.stir_credit > 0.0 else Color(1.0, 1.0, 1.0, 0.5))

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			if event.pressed:
				station.stir_release()
				station.stir_angle((event.position - size * 0.5).angle())
			else:
				station.stir_release()
		elif event is InputEventMouseMotion and _dragging:
			station.stir_angle((event.position - size * 0.5).angle())
			queue_redraw()
