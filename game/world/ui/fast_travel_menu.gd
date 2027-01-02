class_name FastTravelMenu
extends CanvasLayer
## Night Post: pick any visited city and be there. Selection previews instantly.

var here: StringName
## Opened while standing on the world map, where the last city is still a valid stop.
var from_map := false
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
	var font: Font = ThemeDB.fallback_font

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

	func _draw() -> void:
		var e := 1.0 - pow(1.0 - enter, 3.0)
		var s := size
		var place: Dictionary = WorldData.PLACES[rows[sel]]
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.025, 0.06, 0.78 * e))
		# map card on the right
		var mw := s.x * 0.5
		var off := (1.0 - e) * 500.0
		draw_set_transform(Vector2(s.x * 0.47 + off, s.y * 0.17), 0.035)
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
			if rows[i] == here and not get_parent().from_map:
				draw_string(font, Vector2(x + 232, y0 + i * 74.0 + 38), "you are here", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("0b0912") if on else Color("ffd400"))
		draw_set_transform(Vector2.ZERO)
		draw_string(font, Vector2(s.x * 0.47, s.y - 60), place["tag"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, e))


func _ready() -> void:
	layer = 30
	add_to_group("world_modal")
	_view = View.new()
	for p in WorldData.ORDER:
		if WorldBridge.visited(p) or p == here:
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
	if _view.leaving >= 0.0:
		return
	var n := _view.rows.size()
	if WorldBridge.is_down(event):
		_view.sel = (_view.sel + 1) % n
		Audio.play_sfx(&"ui_move")
	elif WorldBridge.is_up(event):
		_view.sel = posmod(_view.sel - 1, n)
		Audio.play_sfx(&"ui_move")
	elif WorldBridge.is_cancel(event):
		get_viewport().set_input_as_handled()
		queue_free()
	elif WorldBridge.is_confirm(event):
		get_viewport().set_input_as_handled()
		choose()


func choose() -> void:
	var target: StringName = _view.rows[_view.sel]
	if target == here and not from_map:
		queue_free()
		return
	_view.leaving = 0.0
	Audio.play_sfx(&"fast_travel")
	ScreenWipe.cover(self, WorldData.PLACES[target]["accent"], func() -> void: 
		GameState.respawn_enemies()
		WorldBridge.go(target, "post"))
