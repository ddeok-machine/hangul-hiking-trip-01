extends CanvasLayer
## The 막걸리 아저씨's shop panel (Prompt 9g-i): the backpack's look (foraging.backpack_hud) and
## navigation (the movement keys of both players, the D-pad and the stick, a held direction
## repeating after repeat_delay then every repeat_interval, the list scrolling to keep the
## selected row in view), with a row per item of the stock: name_ko, English name, the price in
## DDEOK and what is left. Space / cross (either player) buys one of the selected row; Esc / circle
## and the Close button ask the map to close it. It runs while the tree is paused.

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")
const ItemIcon := preload("res://scenes/foraging/item_icon.gd")
const BackpackLogic := preload("res://scenes/foraging/backpack.gd")

## The panel should close (Esc, circle or the Close button). The map unpauses on this.
signal close_requested
## One was bought (the Shop.buy result).
signal bought(result: Dictionary)

const FOLLOW_FRAMES := 3

var _shop
var _inventory
var _tools
var _look: Dictionary = {}
var _texts: Dictionary = {}
var _root: Control
var _panel: PanelContainer
var _title: Label
var _ddeok: Label
var _close_button: Button
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _message: Label
var _hint: Label
var _follow_frames := 0
## The direction held: {action, source ("key", "button" or "axis"), code, device, side, beyond}, or {}.
var _hold: Dictionary = {}
var _hold_left := 0.0


## `shop` is the Shop, `look` is foraging.backpack_hud (colours, sizes, the repeat timing) and
## `seller_config` is animals.seller.
func setup(shop, inventory, tools, look: Dictionary, seller_config: Dictionary) -> void:
	layer = 12  # as the backpack: over the hover name, under the pause menu and the death beat's dim
	name = "ShopHud"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shop = shop
	_inventory = inventory
	_tools = tools
	_look = look
	_texts = seller_config["shop"]
	var text_color := _color(look["text_color"])
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.position = _vec(look["position"])
	_panel.size = _vec(look["size"])
	_panel.custom_minimum_size = _vec(look["size"])
	var back := StyleBoxFlat.new()
	back.bg_color = Color(_color(look["panel_color"]), float(look["panel_alpha"]))
	back.set_corner_radius_all(10)
	back.set_content_margin_all(16.0)
	_panel.add_theme_stylebox_override("panel", back)
	_root.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	_title = _label("Title", int(look["title_font_size"]), text_color)
	_title.text = String(_texts["title"])
	_title.add_theme_font_override("font", FONT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_close_button = Button.new()
	_close_button.name = "Close"
	_close_button.text = String(_texts["close_text"])
	_close_button.focus_mode = Control.FOCUS_NONE
	_close_button.add_theme_font_size_override("font_size", int(look["button_font_size"]))
	_close_button.pressed.connect(func() -> void: close_requested.emit())
	header.add_child(_close_button)
	_ddeok = _label("Ddeok", int(look["name_font_size"]), _color(look["count_color"]))
	column.add_child(_ddeok)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.add_theme_constant_override("separation", 8)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_rows)
	_message = _label("Message", int(look["message_font_size"]), _color(look["message_color"]))
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.visible = false
	column.add_child(_message)
	_hint = _label("Hint", int(_texts["hint_font_size"]), _color(look["muted_text_color"]))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_hint)
	_inventory.changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	if _inventory != null and _inventory.changed.is_connected(refresh):
		_inventory.changed.disconnect(refresh)


func _process(delta: float) -> void:
	advance_repeat(delta)
	if _follow_frames > 0:
		_follow_frames -= 1
		_show_selected_row()
	if _shop.message != "":
		_shop.tick(delta)
		_update_message()


## Shows or hides the panel to match the Shop and redraws the rows.
func refresh() -> void:
	_root.visible = _shop.is_open
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for index in _shop.rows.size():
		_rows.add_child(_make_row(index))
	_ddeok.text = String(_texts["ddeok_text"]).replace("{ddeok}", str(_inventory.count(_shop.CURRENCY)))
	_hint.text = InputPrompts.fill(String(_texts["hint_text"]))
	_update_message()
	_follow_frames = FOLLOW_FRAMES
	if not _shop.is_open:
		stop_repeat()


func _update_message() -> void:
	_message.visible = _shop.message != ""
	_message.text = _shop.message
	_message.add_theme_color_override("font_color", _color(_look["message_wasted_color" if _shop.message_bad else "message_color"]))


# ---- Keys ----

func _input(event: InputEvent) -> void:
	_watch_release(event)
	if not _shop.is_open:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion) or not event.is_pressed():
		return
	var action := BackpackLogic.action_for(event)
	if action != "":
		var direction := action != "place"
		if direction and event.is_echo():
			get_viewport().set_input_as_handled()  # the list repeats on its own clock
			return
		if _on_key_action(action):
			get_viewport().set_input_as_handled()
			if direction:
				_start_repeat(action, event)
		return
	if event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_requested.emit()


## A movement or place key of either player. True if it did something.
func _on_key_action(action: String) -> bool:
	var result: String = _shop.key(action)
	if result == "":
		return false
	if result == "buy":
		buy_selected()
	refresh()
	return true


## Buys one of the selected row; the line says how it went.
func buy_selected() -> Dictionary:
	var result: Dictionary = _shop.buy(_shop.selected, _inventory, _tools)
	refresh()
	bought.emit(result)
	return result


func advance_repeat(delta: float) -> void:
	if _hold.is_empty():
		return
	if not _shop.is_open:
		stop_repeat()
		return
	if not _hold["beyond"]:
		return
	_hold_left -= delta
	if _hold_left > 0.00001:
		return
	_hold_left = maxf(_hold_left + float(_look["repeat_interval"]), 0.0)
	_on_key_action(_hold["action"])


func stop_repeat() -> void:
	_hold = {}


func repeating() -> bool:
	return not _hold.is_empty()


func _start_repeat(action: String, event: InputEvent) -> void:
	_hold = {"action": action, "device": event.device, "side": 0, "beyond": true}
	if event is InputEventKey:
		_hold["source"] = "key"
		_hold["code"] = _key_code(event)
	elif event is InputEventJoypadButton:
		_hold["source"] = "button"
		_hold["code"] = event.button_index
	else:
		_hold["source"] = "axis"
		_hold["code"] = event.axis
		_hold["side"] = 1 if event.axis_value > 0.0 else -1
	_hold_left = float(_look["repeat_delay"])


static func _key_code(event: InputEventKey) -> int:
	return event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode


## Ends the hold when its key or button is let go, or its stick is back inside the dead zone.
func _watch_release(event: InputEvent) -> void:
	if _hold.is_empty():
		return
	var source: String = _hold["source"]
	if event is InputEventKey:
		if source == "key" and not event.pressed and _key_code(event) == _hold["code"]:
			stop_repeat()
	elif event is InputEventJoypadButton:
		if source == "button" and not event.pressed and event.device == _hold["device"] and event.button_index == _hold["code"]:
			stop_repeat()
	elif event is InputEventJoypadMotion:
		if source != "axis" or event.device != _hold["device"] or event.axis != _hold["code"]:
			return
		var push: float = event.axis_value * float(_hold["side"])
		if push < InputPrompts.stick_release():
			stop_repeat()
			return
		_hold["beyond"] = push >= InputPrompts.stick_threshold()
		if not _hold["beyond"]:
			_hold_left = float(_look["repeat_delay"])


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		stop_repeat()


## Scrolls the list just far enough that the selected row is wholly in view.
func _show_selected_row() -> void:
	if not _scroll.is_visible_in_tree():
		return
	var row := _rows.get_child(_shop.selected) if _shop.selected < _rows.get_child_count() else null
	if row != null:
		_scroll.ensure_control_visible(row)


func _on_row_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _shop.select(index):
			buy_selected()
		get_viewport().set_input_as_handled()


# ---- Rows ----

func _make_row(index: int) -> PanelContainer:
	var item_id: String = _shop.item_of(index)
	var item: Dictionary = Content.item(item_id)
	var left: int = _shop.left_of(index)
	var row := PanelContainer.new()
	row.name = "Row_" + item_id
	row.set_meta("item_id", item_id)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.gui_input.connect(_on_row_input.bind(index))
	var style := StyleBoxFlat.new()
	var chosen: bool = index == _shop.selected
	style.bg_color = _color(_look["selected_row_color" if chosen else "row_color"])
	style.set_corner_radius_all(8)
	style.set_content_margin_all(float(_look["row_padding"]))
	if chosen:
		style.set_border_width_all(int(_look["selected_border_width"]))
		style.border_color = _color(_look["selected_border_color"])
	row.add_theme_stylebox_override("panel", style)
	var beside: Node = row
	var icon_id := String(item.get("icon", ""))
	if icon_id != "" and ItemIcon.is_known(icon_id):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		var icon := ItemIcon.new()
		icon.setup(icon_id, float(_look.get("icon_size", 56.0)))
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(icon)
		beside = line
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beside.add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var text_color := _color(_look["text_color"])
	var name_size := int(_look["name_font_size"])
	var ko := _label("NameKo", name_size, text_color)
	ko.text = String(item.get("name_ko", ""))
	ko.add_theme_font_override("font", FONT)
	top.add_child(ko)
	var en := _label("NameEn", name_size, text_color)
	en.text = String(item.get("name_en", item_id))
	en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(en)
	var price := _label("Price", int(_look["count_font_size"]), _color(_texts["price_color"]))
	price.text = String(_texts["price_text"]).replace("{price}", str(_shop.price_of(index)))
	top.add_child(price)
	var stock := _label("Left", int(_look["description_font_size"]), _color(_look["muted_text_color"] if left > 0 else _texts["sold_out_color"]))
	stock.text = String(_texts["left_text"]).replace("{left}", str(left)) if left > 0 else String(_texts["sold_out_row_text"])
	stock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(stock)
	var description := _label("Description", int(_look["description_font_size"]), _color(_look["muted_text_color"]))
	description.text = String(item.get("description_en", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(description)
	return row


# ---- What the tests look at ----

func panel_visible() -> bool:
	return _root.visible


func row_count() -> int:
	return _rows.get_child_count()


## A row's labels by node name: "NameKo", "NameEn", "Price", "Left", "Description".
func row_label(index: int, label_name: String) -> Label:
	return _rows.get_child(index).find_child(label_name, true, false) as Label


func row_selected(index: int) -> bool:
	return index == _shop.selected


func message_text() -> String:
	return _message.text if _message.visible else ""


func ddeok_text() -> String:
	return _ddeok.text


func hint_text() -> String:
	return _hint.text


func title_text() -> String:
	return _title.text


func _label(label_name: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = label_name
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _vec(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))


static func _color(value: Array) -> Color:
	return Color(float(value[0]), float(value[1]), float(value[2]))
