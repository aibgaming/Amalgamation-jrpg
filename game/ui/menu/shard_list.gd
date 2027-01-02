class_name ShardList
extends Control
## The list every menu screen is made of. A row is a dictionary:
## label, and optionally right, glyph, color, dim, face, note, value.

signal hovered(index: int)
signal chosen(index: int)
signal cancelled
## Left or right on a row, for settings and page turns.
signal adjusted(index: int, step: int)

var rows: Array[Dictionary] = []
var index := 0
var active := false
var accent := UiKit.PAPER
var row_size := Vector2(600, 60)
var gap := 9.0
var visible_rows := 9
var font_size := 34
## Hides the seam line for lists that sit inside another panel.
var seam := true
var _top := 0
var _open := 0.0
var _slide := {}
var _time := 0.0
## The scroll position on screen, easing toward _top.
var _view := 0.0
## Runs down from 1 on the row that was just chosen.
var _flash := 0.0
var _leaving := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func fill(p_rows: Array[Dictionary], start := 0, animate := true) -> void:
	rows = p_rows
	index = clampi(start, 0, maxi(0, rows.size() - 1))
	_scroll()
	if animate:
		_open = 0.0
		_slide.clear()
		_view = _top
		_flash = 0.0


## Slides the rows back out.
func leave() -> void:
	active = false
	_leaving = true


func focus(on := true) -> void:
	active = on
	if on and not rows.is_empty():
		hovered.emit(index)


func step() -> float:
	return row_size.y + gap


func move(by: int) -> void:
	if rows.is_empty():
		return
	_set_index(wrapi(index + by, 0, rows.size()))


func _set_index(i: int) -> void:
	if i == index:
		return
	index = i
	_scroll()
	Audio.play_sfx(&"ui_move")
	hovered.emit(index)


func _scroll() -> void:
	_top = clampi(_top, maxi(0, index - visible_rows + 1), index)
	_top = clampi(_top, 0, maxi(0, rows.size() - visible_rows))


func confirm() -> void:
	if rows.is_empty():
		return
	if rows[index].get("dim", false):
		Audio.play_sfx(&"ui_error")
	else:
		_flash = 1.0
		chosen.emit(index)


func handle(event: InputEvent) -> bool:
	if not active or not is_visible_in_tree():
		return false
	if UiInput.pressed(event, "up"):
		move(-1)
	elif UiInput.pressed(event, "down"):
		move(1)
	elif UiInput.pressed(event, "left"):
		adjusted.emit(index, -1)
	elif UiInput.pressed(event, "right"):
		adjusted.emit(index, 1)
	elif UiInput.pressed(event, "confirm", false):
		confirm()
	elif UiInput.pressed(event, "cancel", false) or _clicked(event, MOUSE_BUTTON_RIGHT):
		Audio.play_sfx(&"ui_cancel")
		cancelled.emit()
	elif event is InputEventMouseMotion:
		var i := _row_at(event)
		if i >= 0:
			_set_index(i)
		return false
	elif _clicked(event, MOUSE_BUTTON_LEFT):
		if _row_at(event) < 0:
			return false
		_set_index(_row_at(event))
		confirm()
	elif _clicked(event, MOUSE_BUTTON_WHEEL_UP):
		move(-1)
	elif _clicked(event, MOUSE_BUTTON_WHEEL_DOWN):
		move(1)
	else:
		return false
	return true


func _clicked(event: InputEvent, button: MouseButton) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == button


func _row_at(event: InputEventMouse) -> int:
	var p := get_global_transform().affine_inverse() * event.position
	var k := floori(p.y / step())
	if p.x < 0.0 or p.x > row_size.x + _lean(0) or k < 0 or k >= mini(visible_rows, rows.size()):
		return -1
	return _top + k


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	delta = UiKit.real(delta)
	_time += delta
	_open = UiKit.damp(_open, 0.0 if _leaving else 1.0, 13.0, delta)
	_view = UiKit.damp(_view, _top, 20.0, delta)
	_flash = UiKit.damp(_flash, 0.0, 9.0, delta)
	for i in rows.size():
		_slide[i] = UiKit.damp(_slide.get(i, 0.0), 1.0 if i == index else 0.0, 22.0, delta)
	queue_redraw()


func _lean(y: float) -> float:
	return (step() * mini(visible_rows, maxi(rows.size(), 1)) - y) * UiKit.LEAN


func _draw() -> void:
	var shown := mini(visible_rows, rows.size())
	# While it scrolls, a row sliding in or out at either end is drawn faded.
	for i in range(floori(_view), mini(ceili(_view) + shown, rows.size())):
		_draw_row(i, i - _view, clampf(minf(i - _view, shown - 1.0 - i + _view) + 1.0, 0.0, 1.0))
	if seam and shown > 0:
		var h := step() * shown
		draw_line(Vector2(_lean(h) - 16, h), Vector2(_lean(h * (1.0 - _open)) - 16, h * (1.0 - _open)), accent if active else UiKit.ASH, 4.0, true)
	if rows.size() > visible_rows:
		var h := step() * visible_rows
		var a := h * _view / rows.size()
		var b := h * (_view + visible_rows) / rows.size()
		draw_line(Vector2(_lean(a) + row_size.x + 34, a), Vector2(_lean(b) + row_size.x + 34, b), UiKit.ASH, 5.0, true)


func _draw_row(i: int, k: float, shade: float) -> void:
	var r := rows[i]
	var on: float = _slide.get(i, 0.0) if active else 0.0
	# While focus is elsewhere, the chosen row only keeps its coloured edge.
	var held: float = 0.0 if active else _slide.get(i, 0.0)
	var late := clampf(_open * 1.9 - k * 0.09, 0.0, 1.0) * shade
	var dim: bool = r.get("dim", false)
	var tint: Color = r.get("color", accent)
	var y := k * step()
	var pos := Vector2(_lean(y + row_size.y) + (on + held) * 22.0 - (1.0 - late) * 110.0, y)
	if on > 0.03:
		UiKit.shard(self, pos + Vector2(10 + sin(_time * 3.1) * 2.0, 8) * on, row_size, Color(tint if not dim else UiKit.ASH, late), UiKit.LEAN, 14)
	UiKit.shard(self, pos, row_size, Color(UiKit.INK.lerp(UiKit.PAPER, on), 0.92 * late), UiKit.LEAN, 14)
	if held > 0.03:
		UiKit.shard(self, pos, Vector2(12, row_size.y), Color(tint, held * late))
	if _flash > 0.02 and i == index:
		UiKit.shard(self, pos, row_size, Color(tint, _flash * late), UiKit.LEAN, 14)
	var ink := Color((UiKit.ASH if dim else UiKit.PAPER).lerp(UiKit.INK if not dim else UiKit.ASH, on), late)
	var base := pos.y + row_size.y * 0.5 + font_size * 0.36
	var x := pos.x + 34.0
	if r.get("face"):
		draw_texture_rect(r.face, Rect2(pos + Vector2(24, -4), Vector2(row_size.y + 4, row_size.y + 4)), false, Color(1, 1, 1, late))
		x += row_size.y + 6.0
	elif r.has("glyph"):
		if on > 0.4:
			draw_circle(Vector2(pos.x + 42, pos.y + row_size.y * 0.5), 20, Color(UiKit.INK, late), true, -1, true)
		UiKit.glyph(self, Vector2(pos.x + 42, pos.y + row_size.y * 0.5), 13, r.glyph, Color(tint if not dim else UiKit.ASH, late))
		x += 40.0
	if r.has("note"):
		UiKit.text(self, Vector2(x + 3, base - font_size * 0.42), r.label, font_size, ink)
		UiKit.text(self, Vector2(x - 3, base + font_size * 0.5), r.note, 22, Color(ink, 0.75 * late))
	else:
		UiKit.text(self, Vector2(x, base), r.label, font_size, ink)
	var right := pos.x + row_size.x - 18.0
	if r.has("value"):
		UiKit.bar(self, Vector2(right - 230, pos.y + row_size.y * 0.5 - 6), Vector2(210, 12), r.value, 0.0, tint, Color(ink, 0.2))
	elif r.get("right", "") != "":
		UiKit.text(self, Vector2(right, base - 1), r.right, int(font_size * 0.82), ink, 2)
