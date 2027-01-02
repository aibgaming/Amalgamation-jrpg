class_name FastTravelMenu
extends CanvasLayer
## Night Post: pick any open city from the list or the map. After confirming, the party
## sprints there on the world map.

var here: StringName
var _asking := false
var _view: View


class View:
	extends Control
	var rows: Array = []
	var sel := 0
	var slide := 0.0
	var enter := 0.0
	var leaving := -1.0
	var t := 0.0
	var map_tex: Texture2D
	var here: StringName
	var font: Font = UiKit.font()

	func _process(delta: float) -> void:
		t += delta
		enter = minf(1.0, enter + delta * 4.5)
		slide = lerpf(slide, sel, 1.0 - exp(-20.0 * delta))
		if leaving >= 0.0:
			leaving += delta
		queue_redraw()

	func _at(id: StringName) -> Vector2:
		var p := Db.location(id).map_position
		return Vector2(p[0], p[1])

	func _map_xform() -> Transform2D:
		var e := 1.0 - pow(1.0 - enter, 3.0)
		return Transform2D(0.035, Vector2(size.x * 0.47 + (1.0 - e) * 500.0, size.y * 0.17))

	func _list_xform() -> Transform2D:
		return Transform2D(-0.06, Vector2(70, 120))

	## Row under the mouse, on the list or on the map card. -1 when there is none.
	func row_at(p: Vector2) -> int:
		var q := _list_xform().affine_inverse() * p
		if q.x > -70.0 and q.x < 420.0 and q.y > 88.0:
			var i := int((q.y - 88.0) / 74.0)
			if i < rows.size():
				return i
		var m := _map_xform().affine_inverse() * p
		for i in rows.size():
			if m.distance_to(_at(rows[i]) * size.x * 0.5 / WorldData.MAP_SIZE.x) < 34.0:
				return i
		return -1

	func _draw() -> void:
		var e := 1.0 - pow(1.0 - enter, 3.0)
		var s := size
		var place: Dictionary = WorldData.PLACES[rows[sel]]
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.025, 0.06, 0.78 * e))
		# map card on the right
		var mw := s.x * 0.5
		draw_set_transform_matrix(_map_xform())
		var mh := mw * WorldData.MAP_SIZE.y / WorldData.MAP_SIZE.x
		draw_rect(Rect2(-12, -12, mw + 24, mh + 24), place["accent"])
		draw_rect(Rect2(-5, -5, mw + 10, mh + 10), Color("0b0912"))
		if map_tex:
			draw_texture_rect(map_tex, Rect2(0, 0, mw, mh), false)
		var cell := mw / WorldData.MAP_SIZE.x
		for i in rows.size():
			var p := _at(rows[i]) * cell
			var on := i == sel
			var r := (13.0 + sin(t * 7.0) * 3.0) if on else 6.0
			draw_circle(p, r + 4.0, Color("0b0912"))
			draw_circle(p, r, WorldData.PLACES[rows[i]]["accent"] if on else Color.WHITE)
		if here != &"":
			var a := _at(here) * cell
			var b := _at(rows[sel]) * cell
			if a != b:
				var n := 14
				for i in n:
					var k := fmod(float(i) / n + t * 0.25, 1.0)
					draw_circle(a.lerp(b, k) - Vector2(0, sin(k * PI) * 46.0), 3.5, Color("ffd400"))
		draw_set_transform(Vector2.ZERO)
		# list on the left
		draw_set_transform(Vector2(70 - (1.0 - e) * 400.0, 120), -0.06)
		draw_string(font, Vector2(4, 4), "NIGHT POST", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color("ffd400"))
		draw_string(font, Vector2.ZERO, "NIGHT POST", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color.WHITE)
		draw_string(font, Vector2(4, 36), "We deliver. You are the parcel.", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("cfc8e8"))
		var y0 := 92.0
		var sy := y0 + slide * 74.0
		draw_colored_polygon(PackedVector2Array([Vector2(-100, sy - 4), Vector2(430, sy - 12), Vector2(408, sy + 58), Vector2(-100, sy + 54)]), place["accent"])
		for i in rows.size():
			var on := i == sel
			var x := 26.0 if on else 0.0
			draw_string(font, Vector2(x, y0 + i * 74.0 + 40), Db.location(rows[i]).name, HORIZONTAL_ALIGNMENT_LEFT, -1, 40 if on else 32, Color("0b0912") if on else Color.WHITE)
			if rows[i] == here:
				draw_string(font, Vector2(x + 232, y0 + i * 74.0 + 38), "you are here", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("0b0912") if on else Color("ffd400"))
		draw_set_transform(Vector2.ZERO)
		draw_string(font, Vector2(s.x * 0.47, s.y - 60), place["tag"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, e))


func _ready() -> void:
	layer = 30
	add_to_group("world_modal")
	_view = View.new()
	for p in WorldData.ORDER:
		if WorldBridge.visited(p) or WorldBridge.is_unlocked(p) or p == here:
			_view.rows.append(p)
	_view.here = here
	_view.sel = maxi(0, _view.rows.find(here))
	_view.slide = _view.sel
	var path := "res://assets/environments/worldmap/map.png"
	if ResourceLoader.exists(path):
		_view.map_tex = load(path)
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_view)


func _unhandled_input(event: InputEvent) -> void:
	if _view.leaving >= 0.0 or _asking:
		return
	if event is InputEventMouse:
		var row := _view.row_at((_view.make_input_local(event) as InputEventMouse).position)
		if row >= 0:
			_pick(row)
		if event is InputEventMouseButton and event.pressed:
			get_viewport().set_input_as_handled()
			if event.button_index == MOUSE_BUTTON_LEFT and row >= 0:
				choose()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				close()
		return
	var n := _view.rows.size()
	if WorldBridge.is_down(event):
		_pick((_view.sel + 1) % n)
	elif WorldBridge.is_up(event):
		_pick(posmod(_view.sel - 1, n))
	elif WorldBridge.is_cancel(event):
		close()
	elif WorldBridge.is_confirm(event):
		choose()
	else:
		return
	get_viewport().set_input_as_handled()


func _pick(row: int) -> void:
	if row != _view.sel:
		_view.sel = row
		Audio.play_sfx(&"ui_move")


func close() -> void:
	Audio.play_sfx(&"ui_close")
	queue_free()


func choose() -> void:
	var target: StringName = _view.rows[_view.sel]
	if target == here:
		close()
		return
	_asking = true
	TravelConfirm.ask(self, target, _leave.bind(target), func() -> void: _asking = false)


func _leave(target: StringName) -> void:
	_view.leaving = 0.0
	ScreenWipe.cover(self, WorldData.accent(target), WorldBridge.go_map.bind(here, target))
