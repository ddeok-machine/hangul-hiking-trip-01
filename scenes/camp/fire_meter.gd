extends CanvasLayer
## The small fire meter (K3b, placeholder look; K5a moved it): a tall bar of max_fuel cells (one per fuel the fire
## can hold), filled from the bottom by what is left, with a label over it and the time left under it as m:ss.
## K5a: it hangs on the right of the screen directly under both travelers' hearts (centred under the hearts, a
## few pixels below their panel), 25% smaller than it was, and is shortened where the screen is too low so that
## it stops short of the right cooking panel. It reads without colour: the fill's height, the cell lines and the
## numbers say it, and a "!" shows and the fill turns hatched once the fire is dying. It decides nothing; the
## camp tells it what to show. Data: camp.cook.fire_meter.

const FONT := preload("res://art/fonts/NotoSansKR-VariableFont_wght.ttf")

var panel: Panel
var bar: MeterBar

var _cfg: Dictionary
var _cells := 8
var _scale := 1.0
var _hearts  ## the HeartsHud the meter hangs under
var _panel_top := 0.52  ## the cooking panels' top, as a share of the screen's height


func setup(meter_cfg: Dictionary, cells: int) -> void:
	_cfg = meter_cfg
	_cells = cells
	name = "FireMeter"
	layer = int(_cfg["layer"])
	panel = Panel.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = _color4(_cfg["bg"])
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	bar = MeterBar.new()
	bar.name = "Bar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(bar)
	bar.font = FONT
	bar.cfg = _cfg
	bar.cells = _cells
	panel.visible = false


## The hearts panel it hangs under and the top of the cooking panels (a share of the screen's height) it stops short of.
func attach(hearts_hud, cook_panel_top: float) -> void:
	_hearts = hearts_hud
	_panel_top = cook_panel_top


## The rectangle (pixels) the meter keeps to: under the hearts, on the right, above the right cooking panel.
func area() -> Rect2:
	var size := get_viewport().get_visible_rect().size
	var width := float(_cfg["width"]) * size.x
	var under := Rect2(Vector2(size.x - width - 16.0, 0.0), Vector2(width, 0.0))
	var top := 0.0
	if _hearts != null:
		var hearts_rect: Rect2 = _hearts.hearts_area()
		under.position.x = hearts_rect.get_center().x - width / 2.0
		top = _hearts.panel_area().end.y + float(_cfg["gap_px"])
	var floor_y := _panel_top * size.y - float(_cfg["panel_gap_px"])
	var height := minf(float(_cfg["height"]) * size.y, floor_y - top)
	return Rect2(under.position.x, top, width, maxf(height, 0.0))


func is_shown() -> bool:
	return panel != null and panel.visible


## Shows the fire with `left` seconds of `max_s` (low = dying) or hides the meter.
func show_fire(shown: bool, left: float, max_s: float, low: bool, clock: String) -> void:
	panel.visible = shown
	if not shown:
		return
	var rect := area()
	panel.position = rect.position
	panel.size = rect.size
	_scale = clampf(get_viewport().get_visible_rect().size.y / float(_cfg["ref_height"]), float(_cfg["min_scale"]), float(_cfg["max_scale"]))
	bar.scale_factor = _scale
	bar.fraction = clampf(left / maxf(max_s, 0.001), 0.0, 1.0)
	bar.low = low
	bar.clock = clock
	bar.queue_redraw()


static func _color4(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]))


static func _color3(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


class MeterBar extends Control:
	var font: Font
	var cfg: Dictionary = {}
	var cells := 8
	var fraction := 1.0
	var low := false
	var clock := ""
	var scale_factor := 1.0

	func _draw() -> void:
		if cfg.is_empty():
			return
		var label_px := maxi(int(round(float(cfg["label_size"]) * scale_factor)), 8)
		var time_px := maxi(int(round(float(cfg["time_size"]) * scale_factor)), 8)
		var outline := Color(float(cfg["outline"][0]), float(cfg["outline"][1]), float(cfg["outline"][2]))
		var fill := Color(float(cfg["low_fill" if low else "fill"][0]), float(cfg["low_fill" if low else "fill"][1]), float(cfg["low_fill" if low else "fill"][2]))
		var text := Color(float(cfg["text"][0]), float(cfg["text"][1]), float(cfg["text"][2]))
		var head := float(label_px) + 6.0
		var foot := float(time_px) + 8.0
		draw_string(font, Vector2(0.0, float(label_px) + 2.0), String(cfg["label"]), HORIZONTAL_ALIGNMENT_CENTER, size.x, label_px, text)
		var inner := Rect2(size.x * 0.28, head + 4.0, size.x * 0.44, maxf(size.y - head - foot - 8.0, 8.0))
		draw_rect(inner, Color(0.0, 0.0, 0.0, 0.5))
		var filled := Rect2(inner.position.x, inner.end.y - inner.size.y * fraction, inner.size.x, inner.size.y * fraction)
		draw_rect(filled, fill)
		if low:  # hatched too, so "dying" reads without colour
			var y := filled.position.y
			while y < filled.end.y:
				draw_line(Vector2(filled.position.x, y), Vector2(filled.end.x, minf(y + inner.size.x, filled.end.y)), Color(0.0, 0.0, 0.0, 0.55), 1.5)
				y += 5.0
		for i in range(1, cells):
			var cell_y := inner.end.y - inner.size.y * float(i) / float(cells)
			draw_line(Vector2(inner.position.x, cell_y), Vector2(inner.end.x, cell_y), Color(0.0, 0.0, 0.0, 0.8), 1.0)
		draw_rect(inner, outline, false, 2.0)
		draw_string(font, Vector2(0.0, size.y - 4.0), clock, HORIZONTAL_ALIGNMENT_CENTER, size.x, time_px, text)
		if low:
			draw_string(font, Vector2(0.0, inner.position.y + float(label_px) + 2.0), String(cfg["low_mark"]), HORIZONTAL_ALIGNMENT_CENTER, size.x, label_px + 4, Color(1.0, 1.0, 1.0))
