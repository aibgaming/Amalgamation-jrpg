class_name PrologueSkies
extends Control
## Four skies over four skylines, one strip each. They slide in one at a time, then crash
## together into a single torn picture.

const PLACES: Array[StringName] = [&"kilowatt", &"windrow", &"ochre", &"undertow"]

var _views: Array[SubViewport] = []
var _t := 0.0
## 0 apart, 1 crashed together.
var merge := 0.0
var flash := 0.0
var _shake := Vector2.ZERO


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_fit)
	_fit()
	for id in PLACES:
		var v := SubViewport.new()
		v.size = Vector2i(560, 720)
		v.own_world_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		# Borrow the town's own sky without building the town.
		var town: CityBase = (load(Db.location(id).scene.replace(".tscn", ".gd")) as GDScript).new()
		town._environment(town._look())
		for n in town.get_children():
			if n is WorldEnvironment:
				town.remove_child(n)
				v.add_child(n)
		town.free()
		var cam := Camera3D.new()
		cam.fov = 62.0
		cam.rotation.x = 0.36
		v.add_child(cam)
		_views.append(v)


func _fit() -> void:
	UiKit.fit(self)


func _process(delta: float) -> void:
	_t += delta
	for v in _views:
		(v.get_child(v.get_child_count() - 1) as Camera3D).rotation.y += delta * 0.015
	flash = move_toward(flash, 0.0, delta * 1.6)
	_shake = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 26.0 * flash
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
	var w := size.x / 4.0
	var lean := size.y * 0.16
	for i in 4:
		var come := 1.0 - pow(1.0 - clampf((_t - 0.35 - i * 0.55) / 0.6, 0.0, 1.0), 4.0)
		if come <= 0.0:
			continue
		# Strips part before the crash, then overlap in a broken stack.
		var pull := sin(clampf(merge / 0.35, 0.0, 1.0) * PI) * 26.0
		var hit := clampf((merge - 0.35) / 0.65, 0.0, 1.0)
		hit = hit * hit * hit
		var gap := lerpf(14.0 + pull, -3.0, hit)
		var up := -1.0 if i % 2 == 0 else 1.0
		var x := i * w + (i - 1.5) * pull * 0.6
		var y := (1.0 - come) * size.y * 1.1 * up + hit * up * 34.0
		var off := Vector2(0, y) + _shake
		var x0 := x + gap * 0.5 - (lean if i == 0 else 0.0)
		var x1 := x + w - gap * 0.5 + (lean if i == 3 else 0.0)
		var pts := PackedVector2Array([Vector2(x0 + lean * 0.5, -60), Vector2(x1 + lean * 0.5, -60), Vector2(x1 - lean * 0.5, size.y + 60), Vector2(x0 - lean * 0.5, size.y + 60)])
		var uvs := PackedVector2Array()
		for k in 4:
			uvs.append(Vector2((pts[k].x - i * w + lean) / (w + lean * 2.0), pts[k].y / size.y).clamp(Vector2.ZERO, Vector2.ONE))
			pts[k] += off
		if merge < 1.0:
			draw_colored_polygon(pts, Color.WHITE, uvs, _views[i].get_texture())
		else:
			_shards(i, pts, uvs)
		_skyline(i, x, w, off, lean)
		var accent := WorldData.accent(PLACES[i])
		draw_line(pts[0], pts[3], accent.lerp(Color.WHITE, hit), 5.0 + 5.0 * hit)
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.88, 1.0, minf(1.0, flash * 1.3)))


## After the crash each strip is broken into pieces of all four skies.
func _shards(i: int, pts: PackedVector2Array, uvs: PackedVector2Array) -> void:
	var cuts := [0.0, 0.2 + 0.05 * (i % 3), 0.44 - 0.06 * (i % 2), 0.66 + 0.04 * (i % 3), 1.0]
	for k in 4:
		var l0: float = cuts[k]
		var l1: float = cuts[k + 1]
		# The cuts slope, up on one strip and down on the next.
		var s := 0.035 if i % 2 == 0 else -0.035
		var tilt := [s if k > 0 else 0.0, s if k < 3 else 0.0]
		var q := PackedVector2Array([pts[0].lerp(pts[3], l0 + tilt[0]), pts[1].lerp(pts[2], l0 - tilt[0]), pts[1].lerp(pts[2], l1 - tilt[1]), pts[0].lerp(pts[3], l1 + tilt[1])])
		var u := PackedVector2Array([uvs[0].lerp(uvs[3], l0 + tilt[0]), uvs[1].lerp(uvs[2], l0 - tilt[0]), uvs[1].lerp(uvs[2], l1 - tilt[1]), uvs[0].lerp(uvs[3], l1 + tilt[1])])
		draw_colored_polygon(q, Color.WHITE, u, _views[(i + [1, 3, 2, 0][k]) % 4].get_texture())
		if k > 0:
			draw_line(q[0], q[1], Color.WHITE, 5.0)


## Ink shapes along the bottom of each strip, kept inside its slanted edges.
func _skyline(i: int, x: float, w: float, off: Vector2, lean: float) -> void:
	var base := size.y + 70.0
	var shift := -lean * 0.36
	var o := Vector2(x + shift, 0) + off
	var ink := UiKit.INK
	match i:
		0:
			for k: Array in [[0.05, 0.2, 300], [0.24, 0.13, 430], [0.4, 0.2, 250], [0.63, 0.12, 510], [0.77, 0.17, 340]]:
				draw_rect(Rect2(o + Vector2(w * k[0], base - k[2]), Vector2(w * k[1], k[2])), ink)
			for k: Array in [[0.3, 480], [0.69, 600]]:
				draw_line(o + Vector2(w * k[0], base), o + Vector2(w * k[0], base - k[1]), ink, 7.0)
			for k: Array in [[0.09, 250], [0.15, 190], [0.28, 360], [0.46, 200], [0.66, 430], [0.7, 330], [0.84, 270]]:
				draw_rect(Rect2(o + Vector2(w * k[0], base - k[1]), Vector2(13, 17)), Color("ffd070"))
		1:
			_hill(o + Vector2(w * 0.5, base), w * 0.5, 190.0)
			var hub := o + Vector2(w * 0.56, base - 430)
			draw_colored_polygon(PackedVector2Array([hub + Vector2(-17, 0), hub + Vector2(17, 0), hub + Vector2(36, 300), hub + Vector2(-36, 300)]), ink)
			for k in 4:
				var d := Vector2.from_angle(_t * 0.7 + TAU * k / 4.0)
				var n := d.orthogonal()
				draw_colored_polygon(PackedVector2Array([hub + n * 4, hub + d * 150 + n * 22, hub + d * 150 - n * 6, hub - n * 4]), ink)
		2:
			draw_rect(Rect2(o + Vector2(w * 0.04, base - 230), Vector2(w * 0.92, 230)), ink)
			draw_circle(o + Vector2(w * 0.34, base - 230), w * 0.19, ink)
			draw_circle(o + Vector2(w * 0.72, base - 220), w * 0.12, ink)
			for k: Array in [[0.12, 440], [0.56, 510], [0.9, 380]]:
				draw_rect(Rect2(o + Vector2(w * k[0] - 15, base - k[1]), Vector2(30, k[1])), ink)
				draw_circle(o + Vector2(w * k[0], base - k[1]), 23, ink)
		3:
			draw_rect(Rect2(o + Vector2(w * 0.02, base - 120), Vector2(w * 0.95, 120)), ink)
			var at := o + Vector2(w * 0.3, base - 130)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-95, -60), at + Vector2(110, -60), at + Vector2(75, 20), at + Vector2(-70, 20)]), ink)
			draw_line(at, at + Vector2(0, -400), ink, 8.0)
			draw_colored_polygon(PackedVector2Array([at + Vector2(10, -390), at + Vector2(120, -90), at + Vector2(10, -90)]), ink)
			var l := o + Vector2(w * 0.76, base)
			draw_colored_polygon(PackedVector2Array([l + Vector2(-34, 0), l + Vector2(34, 0), l + Vector2(20, -430), l + Vector2(-20, -430)]), ink)
			draw_rect(Rect2(l + Vector2(-27, -480), Vector2(54, 50)), Color("ffe878"))
			draw_rect(Rect2(l + Vector2(-31, -496), Vector2(62, 18)), ink)


func _hill(c: Vector2, half: float, h: float) -> void:
	var pts := PackedVector2Array()
	for k in 13:
		var a := PI * k / 12.0
		pts.append(c + Vector2(-cos(a) * half, -sin(a) * h))
	draw_colored_polygon(pts, UiKit.INK)
