extends CanvasLayer
## Fernanda's backpack: a panel titled "Fernanda's backpack" with one row per item
## in GameState.inventory (Korean name, English name, ×count, and the description
## in smaller text), or "Empty". Placed and sized from foraging.backpack_hud. It
## runs while the tree is paused (process mode ALWAYS). The list scrolls to keep the
## selected row in view. The panel swallows clicks;
## the layer's root does not. Elixir rows can be selected (a click, or the
## players' movement keys and Space / Enter); selecting one asks who drinks it, and
## the answer drinks it (see Backpack). Most other rows can be highlighted too, with
## nothing to do on them yet. E / triangle (spell_open) on a selected row other than the
## notebook asks to drop it; again on that row drops one through `drop_handler`. A direction held in the list repeats its step after
## repeat_delay seconds, then every repeat_interval (the OS key echo is ignored there). A row whose item has an icon (items.json) draws it on the left, `icon_size` pixels square.
## Keys: while it is open, either backpack key, Esc and the Close button ask the
## map to close it; while it is closed, a backpack key asks the map to open it
## through `open_handler` (and is only taken if the map did). This runs in
## _input, ahead of the GUI's own Tab focus navigation, so Tab can't be
## swallowed first; a Tab the map turns down is left alone.
##
## The 수첩 (notebook) row is selectable too: choosing it (Space / Enter or a
## click) shows the notebook view in the panel in place of the list: one cream page
## with the newest note's text only (look: data/series/notebook.json), ◀ ▶ outside
## the page edge when a page exists that way, and a scroll when the text does not
## fit. Flip with A / D or Left / Right, scroll with W / S or Up / Down. Esc (or
## the Back button) returns to the list. A notebook quick key (Q, /) opens the same
## view with no list behind it through `notebook_open_handler`; then Esc or the
## same quick key closes the panel, and the backpack keys do nothing.

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")
const ItemIcon := preload("res://scenes/foraging/item_icon.gd")
const BackpackLogic := preload("res://scenes/foraging/backpack.gd")
const BookLogic := preload("res://scenes/foraging/notebook.gd")
const GroundItems := preload("res://scenes/foraging/ground_items.gd")

## Frames after a redraw during which the list is scrolled to the selected row: the new rows
## are laid out deferred, and wrapped text can take a second pass.
const FOLLOW_FRAMES := 3

## The panel should close (key, Esc or the Close button). The map unpauses on this.
signal close_requested

## Called when a backpack key is pressed while the panel is closed. Returns true
## if the map opened it. Set by the map.
var open_handler := Callable()
## Called with the input action ("notebook_p1" or "notebook_p2") of a notebook quick
## key pressed while the panel is closed. Returns true if the map opened it.
var notebook_open_handler := Callable()
## Called with (item_id, uses) to put one dropped item on the ground (uses: a tool's uses
## left, else -1). Returns true if it did; only then does it leave the bag. Set by the map.
var drop_handler := Callable()
## K3b: the place key on a fuel row calls this with the item's id and returns {ok: bool, text: String} (the
## camp's fire eats it, or says why not). Without one (the other scenes) the key does nothing there.
var feed_handler := Callable()
## K5a: the place key (or a click) on a dish row calls this with (item_id, who): who "" starts it and gets
## {result: "ask", who: [ids]} (the question comes up) or {result: "ate" | "refused", text}; a who eats for that traveler.
## Without one (the other scenes) the key does nothing there. `eat_texts` is the camp's eat block (the question's words).
var eat_handler := Callable()
var eat_texts: Dictionary = {}

var _backpack
var _inventory
## The tool belt (animal scene only, set_tools): its instances are rows "tool:<uid>" after the
## counted items; a click or place on one equips it.
var _tools
var _config: Dictionary = {}
var _root: Control
var _panel: PanelContainer
var _title: Label
var _close_button: Button
var _empty: Label
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _follow_frames := 0
## The direction held in the list: {action, source ("key", "button" or "axis"), code,
## device, side, beyond}, or {}; and the seconds until its next step.
var _hold: Dictionary = {}
var _hold_left := 0.0
var _choice: PanelContainer
var _choice_prompt: Label
var _choice_buttons: Array[Button] = []
var _eat: PanelContainer  ## K5a: "who eats?"
var _eat_prompt: Label
var _eat_row: VBoxContainer  ## K6a: the question's buttons, one under the other
var _eat_scroll: ScrollContainer  ## K6a: ...in a list that scrolls when the buttons are more than fit
var _eat_buttons: Dictionary = {}  ## traveler id (or "cancel") -> Button
var _eat_sig := ""
var _eat_pointed: Button
var _message: Label
var _book: HBoxContainer
var _book_previous: Label
var _book_next: Label
var _book_page: PanelContainer
var _book_scroll: ScrollContainer
var _book_added: Label  ## the lines a scene adds under the note's own text (K4a), under a rule
var _book_rule: HSeparator
var _book_added_text := ""
var _book_text: Label
var _book_hand: Label
var _book_shown_text := ""
var _book_empty: Label
var _book_config: Dictionary = {}
var _book_shown := "<closed>"  # the note id on the page (or "" for the empty state) the last time it was drawn


## `backpack` is the Backpack, `inventory` the Inventory to list, `config` is
## foraging.backpack_hud.
func setup(backpack, inventory, config: Dictionary) -> void:
	layer = 12  # over the hover name (10), under the pause menu (15) and the death beat's dim (20)
	name = "BackpackHud"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_backpack = backpack
	_inventory = inventory
	_config = config
	var text_color := _color(config["text_color"])
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE  # only the panel swallows clicks
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var top_left := _vec(config["position"])
	var panel_size := _vec(config["size"])
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.position = top_left
	_panel.size = panel_size
	_panel.custom_minimum_size = panel_size
	var back := StyleBoxFlat.new()
	back.bg_color = Color(_color(config["panel_color"]), float(config["panel_alpha"]))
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
	_title = _label("Title", int(config["title_font_size"]), text_color)
	_title.text = str(config["title"])
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_close_button = Button.new()
	_close_button.name = "Close"
	_close_button.text = str(config["close_text"])
	_close_button.focus_mode = Control.FOCUS_NONE
	_close_button.add_theme_font_size_override("font_size", int(config["button_font_size"]))
	_close_button.pressed.connect(_on_close_pressed)
	header.add_child(_close_button)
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
	_empty = _label("Empty", int(config["empty_font_size"]), _color(config["muted_text_color"]))
	_empty.text = str(config["empty_text"])
	_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_empty)
	_build_choice(column)
	_build_eat(column)
	_build_book(column)
	_message = _label("Message", int(config["message_font_size"]), _color(config["message_color"]))
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.visible = false
	column.add_child(_message)
	_inventory.changed.connect(refresh)
	GameState.hearts_changed.connect(_on_hearts_changed)
	refresh()


## Lists the belt's tools as rows too (they equip on a click or place key).
func set_tools(belt) -> void:
	if _tools != null and _tools.changed.is_connected(refresh):
		_tools.changed.disconnect(refresh)
	_tools = belt
	if _tools != null:
		_tools.changed.connect(refresh)
	refresh()


## What the rows list: the counted items, then one entry per tool instance.
func _list_items() -> Array:
	var items: Array = _inventory.items()
	if _tools != null:
		for entry in _tools.tools():
			items.append({"id": "tool:%d" % int(entry["uid"]), "count": int(entry["uses"])})
	return items


func _exit_tree() -> void:
	if _tools != null and _tools.changed.is_connected(refresh):
		_tools.changed.disconnect(refresh)
	if _inventory != null and _inventory.changed.is_connected(refresh):
		_inventory.changed.disconnect(refresh)
	if GameState.hearts_changed.is_connected(_on_hearts_changed):
		GameState.hearts_changed.disconnect(_on_hearts_changed)


func _process(delta: float) -> void:
	advance_repeat(delta)
	if _follow_frames > 0:
		_follow_frames -= 1
		_show_selected_row()
	if _backpack.message != "":
		_backpack.tick(delta)
		_update_message()


## Shows or hides the panel to match the Backpack, and redraws the rows.
func refresh() -> void:
	_root.visible = _backpack.is_open
	var items: Array = _list_items()
	_backpack.sync(items)
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for entry in items:
		var id := String(entry["id"])
		if BookLogic.is_note(id):
			continue  # notes live in the 수첩 only, never as a row
		_rows.add_child(_make_row(id, int(entry["count"])))
	var in_book: bool = _backpack.notebook_open
	_empty.visible = _rows.get_child_count() == 0 and not in_book
	_scroll.visible = _rows.get_child_count() > 0 and not in_book
	_update_book(items)
	_update_choice()
	_update_eat()
	_update_message()
	_follow_frames = FOLLOW_FRAMES
	if not _list_active():
		stop_repeat()


## True while the list itself takes the movement keys.
func _list_active() -> bool:
	return _backpack.is_open and not _backpack.notebook_open and not _backpack.choosing and not _backpack.eating


## Counts a held direction on, and steps when its time has come (at most once a call).
func advance_repeat(delta: float) -> void:
	if _hold.is_empty():
		return
	if not _list_active():
		stop_repeat()
		return
	if not _hold["beyond"]:
		return
	_hold_left -= delta
	if _hold_left > 0.00001:
		return
	_hold_left = maxf(_hold_left + float(_config["repeat_interval"]), 0.0)
	_on_key_action(_hold["action"])


func stop_repeat() -> void:
	_hold = {}


## Whether a direction is being held for repeating (tests).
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
	_hold_left = float(_config["repeat_delay"])


static func _key_code(event: InputEventKey) -> int:
	return event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode


## Ends the hold when its key or button is let go, or its stick is back inside the dead zone. A
## stick between the dead zone and the press threshold keeps the hold but does not repeat,
## and the delay starts over.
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
			_hold_left = float(_config["repeat_delay"])


## The window losing the focus can swallow the release.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		stop_repeat()


## Scrolls the list just far enough that the selected row is wholly in view.
func _show_selected_row() -> void:
	if not _scroll.is_visible_in_tree():
		return
	for row in _rows.get_children():
		if row.get_meta("item_id") == _backpack.selected:
			_scroll.ensure_control_visible(row)
			return


## Backpack keys, Esc and the selection keys. The map is paused while it is open,
## so its own _unhandled_input is not reached: this is where the keys are read.
## One Esc does one thing: with the question up it cancels the question only.
func _input(event: InputEvent) -> void:
	_watch_release(event)
	if _backpack.drop_armed != "" and _cancels_drop(event):
		_backpack.cancel_drop()
		_update_message()
		if event.is_action_pressed("ui_cancel"):  # one Esc does one thing: here it takes the question back
			get_viewport().set_input_as_handled()
			return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion) or not event.is_pressed():
		return
	if _backpack.is_open:
		if _backpack.notebook_open:
			_book_input(event)
			return
		var action := BackpackLogic.action_for(event)
		if action != "":
			var direction := action != "place"
			if direction and event.is_echo() and not _backpack.choosing and not _backpack.eating:
				get_viewport().set_input_as_handled()  # the list repeats on its own clock
				return
			var in_list := _list_active()  # (a step in the question starts no repeat)
			if _on_key_action(action):
				get_viewport().set_input_as_handled()
				if direction and in_list:
					_start_repeat(action, event)
			return
		if event.is_echo():
			return
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			if _backpack.choosing or _backpack.eating:
				_backpack.escape()
				refresh()
			else:
				close_requested.emit()
		elif is_backpack_key(event):
			get_viewport().set_input_as_handled()
			close_requested.emit()
		elif event.is_action_pressed("spell_open"):
			get_viewport().set_input_as_handled()
			if InputPrompts.pressed(event, "spell_open"):
				press_drop()
		return
	if event.is_echo():
		return
	if is_backpack_key(event) and open_handler.is_valid() and open_handler.call():
		get_viewport().set_input_as_handled()
		return
	var quick := notebook_action(event)
	if quick != "" and notebook_open_handler.is_valid() and notebook_open_handler.call(quick):
		get_viewport().set_input_as_handled()


## True for a press, other than the drop key, that takes the drop question back: any key,
## button, click or fresh stick push. A held key's echo is not a new press.
func _cancels_drop(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return InputPrompts.stick_edge(event) and not event.is_action_pressed("spell_open")
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		return false
	return event.is_pressed() and not event.is_echo() and not event.is_action_pressed("spell_open")


## The drop key on the selected row: the first press asks, the second drops one. Returns
## "ask", "drop" or "" (nothing to drop here).
func press_drop() -> String:
	if not drop_handler.is_valid() or not _backpack.can_drop():
		return ""
	stop_repeat()
	if _backpack.confirms_drop():
		return "drop" if _drop_selected() else ""
	var item_id: String = _backpack.selected
	if BackpackLogic.is_tool_row(item_id):
		item_id = String(_tools.get_tool(BackpackLogic.tool_uid(item_id))["id"])
	# {spell_open} stays in the text: the line is filled in each time it is drawn
	var question := String(_config["drop_prompt"]).replace("{item}", GroundItems.name_of(item_id))
	_backpack.ask_drop(question, float(_config["drop_confirm_seconds"]))
	refresh()
	return "ask"


func _drop_selected() -> bool:
	var row: String = _backpack.selected
	_backpack.cancel_drop()
	var dropped := false
	if BackpackLogic.is_tool_row(row):
		var uid := BackpackLogic.tool_uid(row)
		var held: Dictionary = _tools.get_tool(uid)
		if not held.is_empty() and drop_handler.call(String(held["id"]), int(held["uses"])):
			dropped = _tools.remove(uid)  # (a removed equipped tool leaves Hands)
	elif _inventory.count(row) > 0 and drop_handler.call(row, -1):
		dropped = _inventory.remove(row)  # the last one takes the row; refresh() moves the selection
	refresh()
	return dropped


## Keys while the notebook shows. The movement keys of both players are the
## notebook's: left / right flip (one page per press), up / down scroll (they
## repeat while held), place does nothing. Esc goes back to the list, or closes the
## panel over a quick-key notebook; so does the quick key that opened it. The
## backpack keys close the panel when the notebook came from the list and do
## nothing when it came from a quick key.
func _book_input(event: InputEvent) -> void:
	var action := BackpackLogic.action_for(event)
	if action != "":
		get_viewport().set_input_as_handled()
		if action == "up" or action == "down":
			scroll_notebook(1 if action == "down" else -1)
		elif (action == "left" or action == "right") and not event.is_echo():
			flip_notebook(1 if action == "right" else -1)
		return
	if event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_escape_book()
	elif notebook_action(event) != "":
		get_viewport().set_input_as_handled()
		if _backpack.notebook_quick and event.is_action_pressed(_backpack.notebook_key):
			close_requested.emit()
	elif is_backpack_key(event):
		get_viewport().set_input_as_handled()
		if not _backpack.notebook_quick:
			close_requested.emit()


## Esc (or Back / Close) over the notebook: back to the list, or out of the panel.
func _escape_book() -> void:
	if _backpack.notebook_open and not _backpack.notebook_quick:
		_backpack.escape()  # back to the list
		refresh()
	else:
		close_requested.emit()  # the map closes the panel (and resumes) through close_backpack()


func _on_close_pressed() -> void:
	if _backpack.notebook_open:
		_escape_book()
	else:
		close_requested.emit()


## Flips the notebook one page: -1 to an older note, +1 to a newer one. False at the end.
func flip_notebook(direction: int) -> bool:
	if not _backpack.notebook_open or not _backpack.book.flip(direction, _inventory.items()):
		return false
	refresh()
	return true


## Scrolls the shown page by `direction` steps (-1 up, +1 down) of notebook.json
## scroll_step pixels, within the page. False if it did not move.
func scroll_notebook(direction: int) -> bool:
	if not _backpack.notebook_open:
		return false
	var before := _book_scroll.scroll_vertical
	_book_scroll.scroll_vertical = clampi(before + direction * int(_book_config["scroll_step"]), 0, notebook_scroll_max())
	return _book_scroll.scroll_vertical != before


## A movement or place key of either player while the panel is open. True if it
## did something (an empty or elixir-free backpack leaves the key alone).
func _on_key_action(action: String) -> bool:
	if _backpack.cancel_drop():  # a move (a repeated one too) or the place key
		_update_message()
	var result: String = _backpack.key(action, _list_items())
	if result == "":
		return false
	if result == "equip":
		equip_row(_backpack.selected)
	elif result == "ask":
		_ask()
	elif result == "drink":
		drink_chosen()
	elif result == "feed":
		if not feed_handler.is_valid():
			return false
		var fed: Dictionary = feed_handler.call(_backpack.selected)
		if String(fed.get("text", "")) != "":
			_backpack.set_message(String(fed["text"]), float(_config["message_seconds"]))
	elif result == "notebook":
		_backpack.show_notebook(_inventory.items())
	elif result == "eat":
		if not eat_handler.is_valid():
			return false
		start_eat(_backpack.selected)
	elif result == "eat_pick":
		eat_for(_backpack.eat_pointed())
	elif result == "eat_part":
		eat_part_for(_backpack.eat_pointed_part())
	elif result == "eat_cancel":
		_backpack.eat_back()
	refresh()
	return true


## K5a: the dish row `item_id` is to be eaten: the camp says whether to ask who first, or has it eaten at once.
func start_eat(item_id: String) -> Dictionary:
	if not eat_handler.is_valid():
		return {}
	var answer: Dictionary = eat_handler.call(item_id, "")
	match String(answer.get("result", "")):
		"ask":
			_backpack.open_eat(item_id, answer["who"], answer.get("labels", {}))
		"ask_part":  # K5b: only one may eat: straight to "Which part?"
			_backpack.open_eat_part(item_id, String(answer["eater"]), answer["parts"], answer["blocked"])
		"ate", "refused":
			_backpack.set_message(String(answer["text"]), float(_config["message_seconds"]))
	refresh()
	return answer


## K5a: `who` eats the dish the question is about; the dish stays when the camp refuses.
func eat_for(who: String) -> Dictionary:
	var item_id: String = _backpack.eat_item
	var asked: Array = _backpack.eat_who.duplicate()
	var labels: Dictionary = _backpack.eat_labels.duplicate()
	_backpack.cancel_eat()
	if who == "" or not eat_handler.is_valid():
		refresh()
		return {}
	var answer: Dictionary = eat_handler.call(item_id, who)
	if String(answer.get("result", "")) == "ask_part":  # K5b: "Which part?" (Cancel goes back to who, if that was asked)
		_backpack.open_eat_part(item_id, String(answer["eater"]), answer["parts"], answer["blocked"])
		_backpack.eat_who.assign(asked)
		_backpack.eat_labels = labels
		refresh()
		return answer
	_backpack.set_message(String(answer.get("text", "")), float(_config["message_seconds"]))
	refresh()
	return answer


## K5b: the part row `row` ({part, side}) is chosen for the traveler the question is about; the tea stays when the
## camp refuses.
func eat_part_for(row: Dictionary) -> Dictionary:
	var item_id: String = _backpack.eat_item
	var eater: String = _backpack.eat_target
	_backpack.cancel_eat()
	if row.is_empty() or not eat_handler.is_valid():
		refresh()
		return {}
	var answer: Dictionary = eat_handler.call(item_id, eater, String(row["part"]), String(row["side"]))
	_backpack.set_message(String(answer.get("text", "")), float(_config["message_seconds"]))
	refresh()
	return answer


## Opens the "who drinks" question for the selected row, with the traveler who has
## fewer hearts picked.
func _ask() -> void:
	_backpack.open_choice(int(GameState.heart_units["nestor"]), int(GameState.heart_units["fernanda"]))


## Drinks the selected elixir for the traveler the question has picked, and shows
## the result line.
func drink_chosen() -> Dictionary:
	var result: Dictionary = _backpack.drink(_inventory, BackpackLogic.CHOICES[_backpack.choice])
	if result["ok"]:
		var words: Dictionary = _config["messages"]
		_backpack.set_message(BackpackLogic.message_for(result, words), float(_config["message_seconds"]), int(result["healed"]) == 0)
	refresh()
	return result


func _on_hearts_changed(_traveler: String, _units: int) -> void:
	_update_choice()


func _on_row_input(event: InputEvent, id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _backpack.select(id, _list_items()):
			if BackpackLogic.is_tool_row(id):
				equip_row(id)
			elif BackpackLogic.is_notebook(id):
				_backpack.show_notebook(_inventory.items())
			elif BackpackLogic.is_dish(id):
				start_eat(id)
			else:
				_ask()
			refresh()
		get_viewport().set_input_as_handled()


## Equips the tool a "tool:<uid>" row shows (equipping the equipped one puts it away: Hands).
func equip_row(id: String) -> bool:
	if _tools == null or not BackpackLogic.is_tool_row(id):
		return false
	var uid := BackpackLogic.tool_uid(id)
	var now: bool = _tools.equipped_uid() != uid
	if not _tools.equip(uid if now else 0):
		return false
	var def: Dictionary = Content.item(String(_tools.get_tool(uid)["id"]))
	_backpack.set_message(("Equipped %s." % def["name_ko"]) if now else "Hands.", float(_config["message_seconds"]))
	refresh()
	return true


func _on_choice_pressed(index: int) -> void:
	_backpack.choice = index
	drink_chosen()


## The question: its prompt, one button per traveler with their hearts, and the
## highlighted button. Hidden unless the question is up.
func _update_choice() -> void:
	_choice.visible = _backpack.is_open and _backpack.choosing
	if not _backpack.choosing:
		return
	var item_name := Content.item_name(_backpack.selected)
	_choice_prompt.text = String(_config["choice_prompt"]).format({"item": item_name})
	for i in BackpackLogic.CHOICES.size():
		var who: String = BackpackLogic.CHOICES[i]
		var hearts := String(_config["hearts_text"]).format({
			"hearts": BackpackLogic.hearts_number(GameState.hearts_for_display(who)),
			"max": str(GameState.max_hearts())})
		_choice_buttons[i].text = String(_config["choice_button_text"]).format({"name": who.capitalize(), "hearts": hearts})
		_style_choice_button(_choice_buttons[i], i == _backpack.choice)


## K5a: the question "who eats?": its prompt, a button for each traveler it lists and Cancel. Hidden unless it is up.
## K5b: its second stage "Which part?": a button for each part that can grow back, the blocked ones greyed with
## their reason (never to be chosen), then Cancel.
func _update_eat() -> void:
	_eat.visible = _backpack.is_open and _backpack.eating
	if not _backpack.eating:
		_eat_sig = ""
		return
	var item_name := Content.item_name(_backpack.eat_item)
	var parting: bool = _backpack.eat_stage == "part"
	if parting:
		_eat_prompt.text = String(eat_texts.get("backpack_part_prompt", "Which part for {who}?")).replace("{who}", String(_backpack.eat_labels.get(_backpack.eat_target, _backpack.eat_target.capitalize()))).replace("{item}", item_name)
	else:
		_eat_prompt.text = String(eat_texts.get("backpack_prompt", "Who eats the {item}?")).replace("{item}", item_name)
	var sig := str([_backpack.eat_stage, _backpack.eat_who, _backpack.eat_labels, _backpack.eat_parts, _backpack.eat_blocked])
	if sig != _eat_sig:
		_eat_sig = sig
		for child in _eat_row.get_children():
			_eat_row.remove_child(child)
			child.queue_free()
		_eat_buttons.clear()
		if parting:
			for i in _backpack.eat_parts.size():
				var index: int = i
				var part_button := _eat_button("EatPart_%d" % i, String(_backpack.eat_parts[i]["label"]))
				part_button.pressed.connect(func() -> void: _on_eat_part_pressed(index))
				_eat_buttons["part_%d" % i] = part_button
			for i in _backpack.eat_blocked.size():
				var entry: Dictionary = _backpack.eat_blocked[i]
				var grey := _eat_button("EatBlocked_%d" % i, "%s  %s" % [entry["label"], entry["reason"]])
				grey.disabled = true
				grey.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_eat_buttons["blocked_%d" % i] = grey
		else:
			for who in _backpack.eat_who:
				var button := _eat_button("Eat_" + who, String(_backpack.eat_labels.get(who, who.capitalize())))
				button.pressed.connect(func() -> void: _on_eat_pressed(who))
				_eat_buttons[who] = button
		var cancel := _eat_button("EatCancel", String(eat_texts.get("backpack_cancel", "Cancel")))
		cancel.pressed.connect(func() -> void: _on_eat_pressed(""))
		_eat_buttons["cancel"] = cancel
		_size_eat_list()
	if parting:
		for i in _backpack.eat_parts.size():
			_style_choice_button(_eat_buttons["part_%d" % i], i == _backpack.eat_choice)
	else:
		for i in _backpack.eat_who.size():
			_style_choice_button(_eat_buttons[_backpack.eat_who[i]], i == _backpack.eat_choice)
	_style_choice_button(_eat_buttons["cancel"], _backpack.eat_choice == _backpack.eat_count())
	var pointed: Button = _eat_buttons["cancel"] if _backpack.eat_choice >= _backpack.eat_count() else (_eat_buttons["part_%d" % _backpack.eat_choice] if parting else _eat_buttons[_backpack.eat_who[_backpack.eat_choice]])
	if _eat_pointed != pointed:  # the list follows the pointer
		_eat_pointed = pointed
		_follow_eat_pointer.call_deferred(pointed)


## K6a: scrolls the question's list so `button` shows (it may have gone by the time this runs).
func _follow_eat_pointer(button: Button) -> void:
	if is_instance_valid(button) and button.is_inside_tree() and _eat_scroll.is_ancestor_of(button):
		var top := int(button.position.y) - 4
		var bottom := int(button.position.y + button.size.y) + 4
		var page := int(_eat_scroll.size.y)
		if top < _eat_scroll.scroll_vertical:
			_eat_scroll.scroll_vertical = maxi(top, 0)
		elif bottom > _eat_scroll.scroll_vertical + page:
			_eat_scroll.scroll_vertical = bottom - page


## K6a: the list is as tall as its buttons, up to eat_list_max_px of the backpack data (past that it scrolls).
func _size_eat_list() -> void:
	var count := _eat_buttons.size()
	var each := float(_vec(_config["choice_button_size"]).y)
	var wanted := float(count) * each + float(maxi(count - 1, 0)) * 8.0
	_eat_scroll.custom_minimum_size = Vector2(_vec(_config["choice_button_size"]).x + 24.0, minf(wanted + 4.0, float(_config.get("eat_list_max_px", 240.0))))
	_eat_pointed = null


## The list that holds the question's buttons (tests ask how tall it is and where it has scrolled to).
func eat_list() -> ScrollContainer:
	return _eat_scroll


func _eat_button(button_name: String, text: String) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = _vec(_config["choice_button_size"])
	button.add_theme_font_size_override("font_size", int(_config["button_font_size"]))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_eat_row.add_child(button)
	return button


func _on_eat_pressed(who: String) -> void:
	if not _backpack.eating:
		return
	if who == "":
		_backpack.eat_back()
		refresh()
	else:
		eat_for(who)


func _on_eat_part_pressed(index: int) -> void:
	if _backpack.eating and _backpack.eat_stage == "part" and index < _backpack.eat_parts.size():
		eat_part_for(_backpack.eat_parts[index])


func _build_eat(column: VBoxContainer) -> void:
	_eat = PanelContainer.new()
	_eat.name = "Eat"
	_eat.visible = false
	_eat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = _color(_config["choice_color"])
	back.set_corner_radius_all(8)
	back.set_content_margin_all(float(_config["choice_padding"]))
	_eat.add_theme_stylebox_override("panel", back)
	column.add_child(_eat)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eat.add_child(box)
	_eat_prompt = _label("Prompt", int(_config["choice_prompt_font_size"]), _color(_config["text_color"]))
	_eat_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_eat_prompt)
	_eat_scroll = ScrollContainer.new()
	_eat_scroll.name = "Scroll"
	_eat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_eat_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	box.add_child(_eat_scroll)
	_eat_row = VBoxContainer.new()
	_eat_row.name = "Buttons"
	_eat_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_eat_row.add_theme_constant_override("separation", 8)
	_eat_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eat_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eat_scroll.add_child(_eat_row)


func eat_visible() -> bool:
	return _eat.visible


func eat_prompt_text() -> String:
	return _eat_prompt.text


## The question's buttons by name: "Eat_<traveler id>" and "EatCancel".
func eat_button(button_name: String) -> Button:
	return _eat_row.find_child(button_name, false, false) as Button


func _update_message() -> void:
	_message.visible = _backpack.message != ""
	_message.text = InputPrompts.fill(_backpack.message)
	_message.add_theme_color_override("font_color", _color(_config["message_wasted_color" if _backpack.message_wasted else "message_color"]))


func _build_choice(column: VBoxContainer) -> void:
	_choice = PanelContainer.new()
	_choice.name = "Choice"
	_choice.visible = false
	_choice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = _color(_config["choice_color"])
	back.set_corner_radius_all(8)
	back.set_content_margin_all(float(_config["choice_padding"]))
	_choice.add_theme_stylebox_override("panel", back)
	column.add_child(_choice)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choice.add_child(box)
	_choice_prompt = _label("Prompt", int(_config["choice_prompt_font_size"]), _color(_config["text_color"]))
	_choice_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_choice_prompt)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(buttons)
	for i in BackpackLogic.CHOICES.size():
		var button := Button.new()
		button.name = "Choice_" + BackpackLogic.CHOICES[i]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = _vec(_config["choice_button_size"])
		button.add_theme_font_size_override("font_size", int(_config["button_font_size"]))
		button.pressed.connect(_on_choice_pressed.bind(i))
		buttons.add_child(button)
		_choice_buttons.append(button)


func _style_choice_button(button: Button, highlighted: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = _color(_config["choice_selected_color" if highlighted else "choice_button_color"])
	style.set_corner_radius_all(8)
	if highlighted:
		style.set_border_width_all(int(_config["choice_selected_border_width"]))
		style.border_color = _color(_config["choice_selected_border_color"])
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, style)


## The input action ("notebook_p1" or "notebook_p2") of a press of a notebook quick
## key, "" for anything else.
static func notebook_action(event: InputEvent) -> String:
	for action in ["notebook_p1", "notebook_p2"]:
		if event.is_action_pressed(action):
			return action
	return ""


## True for a press of either player's backpack key.
static func is_backpack_key(event: InputEvent) -> bool:
	return event.is_action_pressed("backpack_p1") or event.is_action_pressed("backpack_p2")


func panel_rect() -> Rect2:
	return _panel.get_global_rect()


func close_button_rect() -> Rect2:
	return _close_button.get_global_rect()


func panel_visible() -> bool:
	return _root.visible


func row_count() -> int:
	return _rows.get_child_count()


## A row's labels by node name: "NameKo" (absent for an item without a Korean
## name), "NameEn", "Count", "Description".
func row_label(index: int, label_name: String) -> Label:
	return _rows.get_child(index).find_child(label_name, true, false) as Label


func row_rect(index: int) -> Rect2:
	return (_rows.get_child(index) as Control).get_global_rect()


## Whether a row is drawn as the selected one (tests).
func row_selected(index: int) -> bool:
	return _rows.get_child(index).get_meta("item_id") == _backpack.selected and _backpack.selected != ""


func choice_visible() -> bool:
	return _choice.visible


func choice_prompt_text() -> String:
	return _choice_prompt.text


func choice_button(index: int) -> Button:
	return _choice_buttons[index]


func message_text() -> String:
	return _message.text if _message.visible else ""


func empty_visible() -> bool:
	return _empty.visible


func empty_text() -> String:
	return _empty.text


## Whether the notebook view is showing (tests).
func notebook_visible() -> bool:
	return _book.visible and _root.visible


## The text on the shown page ("" for the empty state).
func notebook_text() -> String:
	return _book_shown_text if _book_scroll.visible else ""


## The label of a styled tail (handwritten lines); hidden for a plain page (tests).
func notebook_hand_label() -> Label:
	return _book_hand


## The styled lines on the shown page, "" if the page has none.
func notebook_hand_text() -> String:
	return _book_hand.text if _book_hand.visible else ""


## The empty-state line, "" while a page is shown.
func notebook_empty_text() -> String:
	return _book_empty.text if _book_empty.visible else ""


## Whether the flip indicator that way (-1 previous, +1 next) is drawn.
func notebook_arrow_visible(direction: int) -> bool:
	return (_book_next if direction > 0 else _book_previous).visible


func notebook_arrow_text(direction: int) -> String:
	return (_book_next if direction > 0 else _book_previous).text


## The lines a scene added under the shown page's text ("" if none; tests).
func notebook_added_text() -> String:
	return _book_added_text if _book_scroll.visible else ""


func notebook_added_label() -> Label:
	return _book_added


## How far the shown page can scroll, in pixels (0 if its text fits).
func notebook_scroll_max() -> int:
	var bar := _book_scroll.get_v_scroll_bar()
	return maxi(int(ceil(bar.max_value - bar.page)), 0)


func notebook_scroll() -> int:
	return _book_scroll.scroll_vertical


func notebook_page_rect() -> Rect2:
	return _book_page.get_global_rect()


func notebook_text_label() -> Label:
	return _book_text


func notebook_scroll_container() -> ScrollContainer:
	return _book_scroll


func title_text() -> String:
	return _title.text


func close_text() -> String:
	return _close_button.text


## id of the item a row shows (tests).
func row_id(index: int) -> String:
	return String(_rows.get_child(index).get_meta("item_id"))


## The notebook view: a flip indicator, one cream page (the text scrolls inside it
## when it does not fit), a flip indicator. Hidden until the Backpack says the
## notebook is open. Look: data/series/notebook.json.
func _build_book(column: VBoxContainer) -> void:
	_book_config = Content.notebook
	var nb := _book_config
	_book = HBoxContainer.new()
	_book.name = "Notebook"
	_book.visible = false
	_book.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_book.add_theme_constant_override("separation", 4)
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_book)
	_book_previous = _book_arrow("Previous", str(nb["arrow_previous"]))
	_book_page = PanelContainer.new()
	_book_page.name = "Page"
	_book_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := StyleBoxFlat.new()
	paper.bg_color = _color(nb["page_color"])
	paper.set_corner_radius_all(int(nb["page_corner_radius"]))
	paper.set_content_margin_all(float(nb["page_margin"]))
	_book_page.add_theme_stylebox_override("panel", paper)
	_book.add_child(_book_page)
	_book_scroll = ScrollContainer.new()
	_book_scroll.name = "PageScroll"
	_book_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_book_page.add_child(_book_scroll)
	var body := VBoxContainer.new()  # the page's text, and (for a note with a styled tail) its handwritten lines
	body.name = "PageBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_scroll.add_child(body)
	_book_text = _label("PageText", int(nb["font_size"]), _color(nb["page_text_color"]))
	_book_text.add_theme_font_override("font", FONT)
	_book_text.add_theme_constant_override("line_spacing", int(nb["line_spacing"]))
	_book_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_book_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_book_text)
	_book_hand = _label("PageHand", int(nb["font_size"]), _color(nb["page_text_color"]))
	_book_hand.add_theme_constant_override("line_spacing", int(nb["line_spacing"]))
	_book_hand.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_book_hand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book_hand.visible = false
	body.add_child(_book_hand)
	_book_rule = HSeparator.new()
	_book_rule.name = "AddedRule"
	_book_rule.add_theme_constant_override("separation", int(nb.get("added_gap", 16)))
	_book_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_rule.visible = false
	body.add_child(_book_rule)
	_book_added = _label("PageAdded", int(nb["font_size"]), _color(nb["page_text_color"]))
	_book_added.add_theme_font_override("font", FONT)
	_book_added.add_theme_constant_override("line_spacing", int(nb["line_spacing"]))
	_book_added.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_book_added.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book_added.visible = false
	body.add_child(_book_added)
	_book_empty = _label("PageEmpty", int(nb["empty_font_size"]), _color(nb["page_empty_text_color"]))
	_book_empty.add_theme_font_override("font", FONT)
	_book_empty.text = str(nb["empty_text"])
	_book_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_book_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_book_empty.visible = false
	_book_page.add_child(_book_empty)
	_book_next = _book_arrow("Next", str(nb["arrow_next"]))
	_book.move_child(_book_previous.get_parent(), 0)


## Dresses the styled tail of a page in a note style of notebook.json 'styles': another ink colour,
## a slant (the font's shear), a bigger size and a lower alpha (smudged).
func _style_hand(look: Dictionary) -> void:
	_style_label(_book_hand, look)


func _style_label(label: Label, look: Dictionary) -> void:
	var font := FontVariation.new()
	font.base_font = FONT
	font.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(float(look["skew"]), 1.0), Vector2.ZERO)
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", roundi(float(_book_config["font_size"]) * float(look["font_scale"])))
	label.add_theme_color_override("font_color", _color(look["color"]))
	label.modulate.a = float(look["alpha"])


## A flip indicator: a label in a fixed-width cell added to the notebook row, so the
## page does not shift when the indicator hides.
func _book_arrow(label_name: String, glyph: String) -> Label:
	var cell := Control.new()
	cell.name = label_name + "Cell"
	cell.custom_minimum_size = Vector2(float(_book_config["arrow_width"]), 0.0)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(cell)
	var arrow := _label(label_name, int(_book_config["arrow_font_size"]), _color(_book_config["arrow_color"]))
	arrow.add_theme_font_override("font", FONT)
	arrow.text = glyph
	arrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cell.add_child(arrow)
	return arrow


## Shows or hides the notebook view to match the Backpack and fills in the shown page.
func _update_book(items: Array) -> void:
	var open: bool = _backpack.notebook_open
	_book.visible = open
	if not open:
		_title.text = str(_config["title"])
		_close_button.text = str(_config["close_text"])
		_book_shown = "<closed>"
		return
	_title.text = str(_book_config["title"])
	_close_button.text = str(_book_config["close_text" if _backpack.notebook_quick else "back_text"])
	var id: String = _backpack.book.current_id(items)
	var text: String = _backpack.book.page_text(items)
	if id != _book_shown:  # a new page starts at its top
		_book_shown = id
		_book_scroll.scroll_vertical = 0
	var style: Dictionary = _backpack.book.page_style(items)
	_book_shown_text = text
	if style.is_empty() or not _book_config.get("styles", {}).has(String(style["style"])):
		_book_text.text = text
		_book_text.visible = true
		_book_hand.visible = false
		_book_hand.text = ""
	else:  # a note whose last lines are handwritten (or otherwise styled): the plain lines, then the styled ones
		var parts: Array[String] = BookLogic.split_at_line(text, int(style["from_line"]))
		_book_text.text = parts[0]
		_book_text.visible = parts[0] != ""
		_style_hand(_book_config["styles"][String(style["style"])])
		_book_hand.text = parts[1]
		_book_hand.visible = parts[1] != ""
	var added: String = _backpack.book.page_added(items)  # (a scene's own lines: under a rule, in their own ink)
	_book_added_text = added
	if added != "" and _book_config.get("styles", {}).has("added"):
		_style_label(_book_added, _book_config["styles"]["added"])
	_book_added.text = added
	_book_added.visible = added != ""
	_book_rule.visible = added != ""
	_book_scroll.visible = text != ""
	_book_empty.visible = text == ""
	_book_previous.visible = _backpack.book.has_previous(items)
	_book_next.visible = _backpack.book.has_next(items)


func _make_row(id: String, count: int) -> PanelContainer:
	var tool_uid := BackpackLogic.tool_uid(id)
	var item: Dictionary = Content.item(String(_tools.get_tool(tool_uid)["id"])) if tool_uid > 0 else Content.item(id)
	var row := PanelContainer.new()
	row.name = "Row_" + id
	row.set_meta("item_id", id)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	var chosen: bool = id == _backpack.selected
	style.bg_color = _color(_config["selected_row_color" if chosen else "row_color"])
	style.set_corner_radius_all(8)
	style.set_content_margin_all(float(_config["row_padding"]))
	if chosen:
		style.set_border_width_all(int(_config["selected_border_width"]))
		style.border_color = _color(_config["selected_border_color"])
	row.add_theme_stylebox_override("panel", style)
	if BackpackLogic.is_selectable(id):
		row.mouse_filter = Control.MOUSE_FILTER_STOP  # only elixir rows take clicks
		row.gui_input.connect(_on_row_input.bind(id))
	var icon_id := String(item.get("icon", ""))
	var beside: Node = row
	if icon_id != "":
		if ItemIcon.is_known(icon_id):
			var line := HBoxContainer.new()  # the icon, then the usual row text
			line.add_theme_constant_override("separation", 12)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(line)
			var icon := ItemIcon.new()
			var icon_size := float(_config.get("icon_size", 56.0))
			icon.setup(icon_id, icon_size)
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(icon)
			beside = line
		else:
			push_warning("Item '%s' has unknown icon '%s'" % [id, icon_id])
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beside.add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var text_color := _color(_config["text_color"])
	var name_size := int(_config["name_font_size"])
	if String(item.get("name_ko", "")) != "":
		var ko := _label("NameKo", name_size, text_color)
		ko.text = Content.item_name(id) if bool(item.get("plain", false)) else String(item["name_ko"])  # (a plain dish: with the mark)
		ko.add_theme_font_override("font", FONT)
		top.add_child(ko)
	var en := _label("NameEn", name_size, text_color)
	en.text = String(item.get("name_en", id))
	if bool(item.get("plain", false)) and String(item.get("name_ko", "")) != "" and Content.plain_mark != "" and en.text.ends_with(" " + Content.plain_mark):
		en.text = en.text.left(en.text.length() - Content.plain_mark.length() - 1)  # (K6a: the Korean name carries the mark; once is enough)
	en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(en)
	var amount := _label("Count", int(_config["count_font_size"]), _color(_config["count_color"]))
	amount.text = "×%d" % count
	if tool_uid > 0:  # a tool instance: its uses left, and whether it is the one in hand
		amount.text = "%d/%d uses%s" % [count, int(item["uses"]), " · equipped" if _tools.equipped_uid() == tool_uid else ""]
	top.add_child(amount)
	var description := _label("Description", int(_config["description_font_size"]), _color(_config["muted_text_color"]))
	description.text = String(item.get("description_en", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(description)
	return row


func _label(label_name: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = label_name
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _vec(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))


func _color(value: Array) -> Color:
	return Color(float(value[0]), float(value[1]), float(value[2]))
