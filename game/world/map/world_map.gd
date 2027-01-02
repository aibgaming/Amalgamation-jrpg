class_name WorldMap
extends Node
## Pixel-art overworld. The party walks it, or any open city can be clicked: after a
## confirmation they sprint there along the roads, and the camera dives into the city
## before the 3D scene opens from above.

const ART := "res://assets/environments/worldmap/"
const SPEED := 62.0
const ENTER_RANGE := 20.0
## Screen pixels per map pixel: walking, all cities in view, and sprinting.
const ZOOM_WALK := 4.0
const ZOOM_ALL := 2.0
const ZOOM_DASH := 3.0
const ALL_CENTER := Vector2(472, 326)
const DASH_SPEED := 300.0
const FOLLOW_GAP := 15.0
const WALK_FRAMES := 2
const RUN_FRAMES := 8

var hud: WorldHud
var near: StringName
## City under the mouse, or picked with the stick while all cities are in view.
var focus: StringName
var overview := false
## Path the party would take to `focus`.
var route := PackedVector2Array()
var _view: SubViewport
var _holder: SubViewportContainer
var _cam: Camera2D
var _heroes: Array[Sprite2D] = []
var _trail: Array[Vector2] = []
var _pos := Vector2.ZERO
var _dir := 0
var _walk := 0.0
var _mask: Image
var _leaving := false
var _clouds: Array[Sprite2D] = []
var _names: Dictionary = {}
var _name_layer := CanvasLayer.new()
var _overlay: MapOverlay
var _grid: AStarGrid2D
var _mouse := Vector2(-1, -1)
var _zoom_tween: Tween
var _dashing := false
var _dash_time := 0.0
var _dash_len := 0.0
var _dashed := 0.0
var _haste := 1.0
var _blink := 2.0
var _echo: ShaderMaterial


func _ready() -> void:
	WorldBridge.sync_party()
	GameState.location = &""
	_mask = (load(ART + "walk_mask.png") as Texture2D).get_image()
	if _mask.is_compressed():
		_mask.decompress()
	_holder = SubViewportContainer.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.stretch = true
	_holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_view = SubViewport.new()
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_view.snap_2d_transforms_to_pixel = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_holder.add_child(_view)
	var map := Sprite2D.new()
	map.texture = load(ART + "map.png")
	map.centered = false
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/map_water.gdshader")
	map.material = m
	_view.add_child(map)
	_name_layer.layer = 2
	add_child(_name_layer)
	for id in WorldData.ORDER:
		_marker(id)
	var ysort := Node2D.new()
	ysort.y_sort_enabled = true
	_view.add_child(ysort)
	_pos = place_pos(WorldBridge.map_place) + Vector2(0, 12)
	for id in WorldBridge.walkers():
		var path := ART + id + ".png"
		if not ResourceLoader.exists(path):
			continue
		var s := Sprite2D.new()
		s.texture = load(path)
		s.hframes = 14
		s.vframes = 4
		s.offset = Vector2(0, -12)
		s.position = _pos
		var sh := Sprite2D.new()
		sh.texture = _shadow_texture()
		sh.show_behind_parent = true
		s.add_child(sh)
		ysort.add_child(s)
		_heroes.append(s)
	for i in 64:
		_trail.append(_pos + Vector2(i, 0))
	_make_clouds()
	_cam = Camera2D.new()
	_cam.position = _pos
	_cam.limit_left = 0
	_cam.limit_top = 0
	_cam.limit_right = int(WorldData.MAP_SIZE.x)
	_cam.limit_bottom = int(WorldData.MAP_SIZE.y)
	_view.add_child(_cam)
	_cam.make_current()
	_overlay = MapOverlay.new()
	_overlay.map = self
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_layer.add_child(_overlay)
	_name_layer.move_child(_overlay, 0)
	hud = WorldHud.new()
	add_child(hud)
	hud.set_colors(Color("ffd400"), Color.WHITE)
	Audio.play_bgm(&"world_map")
	Audio.play_ambience(&"")
	Audio.play_sfx(&"map_zoom_out")
	_cam.zoom = Vector2.ONE * 20.0
	_zoom_to(ZOOM_WALK, 0.9)
	if WorldBridge.travel_to != &"":
		var target := WorldBridge.travel_to
		WorldBridge.travel_to = &""
		travel(target, 0.5)


static func place_pos(id: StringName) -> Vector2:
	var p := Db.location(id).map_position
	return Vector2(p[0], p[1])


## City names are drawn above the pixel view at full resolution so they stay readable.
func _marker(id: StringName) -> void:
	var l := Label.new()
	l.text = Db.location(id).name if WorldBridge.is_unlocked(id) else "???"
	l.add_theme_font_override("font", UiKit.font())
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color("0b0912"))
	l.add_theme_constant_override("outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(300, 34)
	_name_layer.add_child(l)
	_names[id] = l


func zoom() -> float:
	return _cam.zoom.x


func leaving() -> bool:
	return _leaving


func to_screen(p: Vector2) -> Vector2:
	return (p - _cam.get_screen_center_position()) * _cam.zoom + Vector2(_view.size) * 0.5


func to_map(p: Vector2) -> Vector2:
	return (p - Vector2(_view.size) * 0.5) / _cam.zoom + _cam.get_screen_center_position()


func _place_names() -> void:
	for id: StringName in _names:
		var l: Label = _names[id]
		var big := 1.18 if id == focus else 1.0
		l.pivot_offset = l.size * 0.5
		l.scale = l.scale.lerp(Vector2.ONE * big, 0.25)
		l.position = to_screen(place_pos(id) + Vector2(0, 18)) - Vector2(150, 0)
		l.modulate.a = clampf(2.0 - zoom() / ZOOM_WALK, 0.0, 1.0)


func _zoom_to(z: float, time: float) -> void:
	if _zoom_tween:
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(_cam, "zoom", Vector2.ONE * z, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _shadow_texture() -> Texture2D:
	var img := Image.create(12, 5, false, Image.FORMAT_RGBA8)
	for y in 5:
		for x in 12:
			if Vector2((x - 5.5) / 6.0, (y - 2.0) / 2.5).length() < 1.0:
				img.set_pixel(x, y, Color(0.02, 0.01, 0.06, 0.4))
	return ImageTexture.create_from_image(img)


func _make_clouds() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 7:
		var img := Image.create(96, 44, false, Image.FORMAT_RGBA8)
		for j in 7:
			var c := Vector2(r.randf_range(20, 76), r.randf_range(16, 28))
			var rad := r.randf_range(8, 16)
			for y in 44:
				for x in 96:
					if Vector2(x - c.x, (y - c.y) * 1.5).length() < rad:
						img.set_pixel(x, y, Color(0.04, 0.02, 0.14, 0.2))
		var s := Sprite2D.new()
		s.texture = ImageTexture.create_from_image(img)
		s.position = Vector2(r.randf_range(0, 960), r.randf_range(30, 610))
		s.scale = Vector2.ONE * r.randf_range(1.0, 1.8)
		s.z_index = 4
		_view.add_child(s)
		_clouds.append(s)


func can_walk(p: Vector2) -> bool:
	var c := Vector2i(p / 4.0)
	if c.x < 0 or c.y < 0 or c.x >= _mask.get_width() or c.y >= _mask.get_height():
		return false
	return _mask.get_pixelv(c).r > 0.5


func busy() -> bool:
	return _leaving or not get_tree().get_nodes_in_group("world_modal").is_empty()


func _exit_tree() -> void:
	Menus.locked = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _process(delta: float) -> void:
	Menus.locked = busy() or overview
	for c in _clouds:
		c.position.x = fmod(c.position.x + delta * 5.0 + 120.0, 1200.0) - 120.0
	if _dashing:
		_dash(delta)
	elif not _leaving:
		_move(Vector2.ZERO if busy() or overview else WorldBridge.move_vector(), delta)
		_follow_camera(delta)
		_find_focus()
	_place_names()
	near = &""
	for id in WorldData.ORDER:
		if _pos.distance_to(place_pos(id) + Vector2(0, 10)) < ENTER_RANGE:
			near = id
	var prompt := ""
	if near != &"" and not busy() and not overview:
		prompt = "Enter " + Db.location(near).name if WorldBridge.is_unlocked(near) else "The way is not open yet"
		hud.set_colors(WorldData.accent(near), Color.WHITE)
	hud.set_prompt(prompt)
	hud.set_objective("" if busy() else WorldBridge.objective())


func _follow_camera(delta: float) -> void:
	var want := _pos
	if overview:
		want = ALL_CENTER
		if focus != &"":
			want.y = lerpf(want.y, place_pos(focus).y, 0.14)
	# Keep the target inside the map, so the camera never lags behind its own limits.
	var half := Vector2(_view.size) * 0.5 / _cam.zoom
	if half.x < WorldData.MAP_SIZE.x * 0.5 and half.y < WorldData.MAP_SIZE.y * 0.5:
		want = want.clamp(half, WorldData.MAP_SIZE - half)
	_cam.position = want.lerp(_cam.position, exp(-8.0 * delta))


func _find_focus() -> void:
	if not get_tree().get_nodes_in_group("world_modal").is_empty():
		return
	if _mouse.x >= 0.0:
		_set_focus(city_at(_mouse))
	elif not overview:
		_set_focus(&"")


func city_at(screen: Vector2) -> StringName:
	if zoom() > ZOOM_WALK + 0.5:
		return &""
	var p := to_map(screen)
	for id in WorldData.ORDER:
		if Rect2(place_pos(id) + Vector2(-50, -64), Vector2(100, 96)).has_point(p):
			return id
	return &""


func _set_focus(id: StringName) -> void:
	if id == focus:
		return
	focus = id
	route = PackedVector2Array()
	if id == &"":
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return
	Audio.play_sfx(&"ui_move")
	if _mouse.x >= 0.0:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	if WorldBridge.is_unlocked(id):
		route = find_route(_pos, place_pos(id) + Vector2(0, 10))


func _build_grid() -> void:
	var roads := (load(ART + "road_mask.png") as Texture2D).get_image()
	if roads.is_compressed():
		roads.decompress()
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, _mask.get_size())
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for y in _mask.get_height():
		for x in _mask.get_width():
			var c := Vector2i(x, y)
			if _mask.get_pixelv(c).r <= 0.5:
				_grid.set_point_solid(c)
			elif roads.get_pixelv(c).r <= 0.5:
				_grid.set_point_weight_scale(c, 3.0)


## Walkable way between two map points that prefers the roads.
func find_route(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _grid == null:
		_build_grid()
	var out := PackedVector2Array([from])
	var cells := _grid.get_id_path(Vector2i(from / 4.0), Vector2i(to / 4.0), true)
	for i in range(1, cells.size() - 1):
		# Averaging three neighbours rounds off the grid's corners.
		out.append((Vector2(cells[i - 1] + cells[i] + cells[i + 1]) / 3.0 + Vector2(0.5, 0.5)) * 4.0)
	out.append(to)
	return out


static func length_of(path: PackedVector2Array) -> float:
	var n := 0.0
	for i in path.size() - 1:
		n += path[i].distance_to(path[i + 1])
	return n


static func sample(path: PackedVector2Array, dist: float) -> Vector2:
	for i in path.size() - 1:
		var l := path[i].distance_to(path[i + 1])
		if dist <= l:
			return path[i].lerp(path[i + 1], maxf(dist, 0.0) / maxf(l, 0.001))
		dist -= l
	return path[-1]


func _dir_of(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 1 if v.x < 0 else 2
	return 3 if v.y < 0 else 0


func _move(v: Vector2, delta: float) -> void:
	var moving := v.length() > 0.15
	if moving:
		_mouse = Vector2(-1, -1)
		var step := v.limit_length(1.0) * SPEED * delta
		# slide along coasts and mountains one axis at a time
		if can_walk(_pos + Vector2(step.x, 0)):
			_pos.x += step.x
		if can_walk(_pos + Vector2(0, step.y)):
			_pos.y += step.y
		_dir = _dir_of(v)
		if int(_walk + delta * 10.0) % 3 == 0 and int(_walk) % 3 == 2:
			Audio.play_sfx(&"map_step", 0.5, 0.1)
		_walk += delta * 10.0
		if _trail[0].distance_to(_pos) > 1.0:
			_trail.push_front(_pos)
			_trail.resize(mini(_trail.size(), 64))
	_blink -= delta
	if _blink < -0.14:
		_blink = randf_range(1.5, 4.0)
	for i in _heroes.size():
		var h := _heroes[i]
		var target := _pos if i == 0 else _trail[mini(i * 15, _trail.size() - 1)]
		var d := target - h.position
		var dir := _dir
		if i > 0 and d.length() > 0.3:
			dir = _dir_of(d)
			h.set_meta("dir", dir)
		elif i > 0:
			dir = h.get_meta("dir", 0)
		h.position = h.position.lerp(target, 1.0 if i == 0 else 1.0 - exp(-14.0 * delta))
		var still := 1 if _blink < 0.0 and i == int(_walk) % _heroes.size() else 0
		h.frame = dir * h.hframes + (WALK_FRAMES + int(_walk + i * 2) % 6 if moving else still)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (_overlay.make_input_local(event) as InputEventMouse).position


func _unhandled_input(event: InputEvent) -> void:
	if _leaving and (WorldBridge.is_confirm(event) or (event is InputEventMouseButton and event.pressed)):
		_haste = 3.0
	if busy():
		return
	if event is InputEventMouseButton:
		if event.pressed:
			_click(event.button_index)
		return
	if event.is_action_pressed(&"map") or (overview and WorldBridge.is_cancel(event)):
		get_viewport().set_input_as_handled()
		set_overview(not overview)
	elif overview and WorldBridge.is_confirm(event):
		get_viewport().set_input_as_handled()
		ask_travel(focus)
	elif overview:
		for a: Array in [[&"ui_left", &"move_left", Vector2.LEFT], [&"ui_right", &"move_right", Vector2.RIGHT], [&"ui_up", &"move_forward", Vector2.UP], [&"ui_down", &"move_back", Vector2.DOWN]]:
			if event.is_action_pressed(a[0]) or event.is_action_pressed(a[1]):
				_mouse = Vector2(-1, -1)
				_step_focus(a[2])
				break
	elif WorldBridge.is_confirm(event) and near != &"" and WorldBridge.is_unlocked(near):
		get_viewport().set_input_as_handled()
		enter(near)


func _click(button: int) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			_set_focus(city_at(_mouse))
			if focus != &"":
				ask_travel(focus)
		MOUSE_BUTTON_RIGHT:
			if overview:
				set_overview(false)
		MOUSE_BUTTON_WHEEL_DOWN:
			set_overview(true)
		MOUSE_BUTTON_WHEEL_UP:
			set_overview(false)


## Pulls back until every city is in view.
func set_overview(on: bool) -> void:
	if on == overview:
		return
	overview = on
	Audio.play_sfx(&"ui_open" if on else &"ui_close")
	_zoom_to(ZOOM_ALL if on else ZOOM_WALK, 0.45)
	if on and focus == &"":
		_set_focus(near if near != &"" else WorldBridge.map_place)


func _step_focus(way: Vector2) -> void:
	var from := place_pos(focus) if focus != &"" else _pos
	var best := INF
	var pick := focus
	for id in WorldData.ORDER:
		var d := place_pos(id) - from
		if id == focus or d.normalized().dot(way) < 0.35:
			continue
		var cost := d.length() * (2.0 - d.normalized().dot(way))
		if cost < best:
			best = cost
			pick = id
	_set_focus(pick)


func ask_travel(id: StringName) -> void:
	if id == &"" or busy():
		return
	if not WorldBridge.is_unlocked(id):
		Audio.play_sfx(&"ui_error")
		hud.set_colors(WorldData.accent(id), Color.WHITE)
		hud.notice("The way is not open yet")
		return
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	TravelConfirm.ask(self, id, travel.bind(id))


## The party gathers, hops, then sprints along the roads and straight into the city.
func travel(id: StringName, wait := 0.0) -> void:
	if _leaving:
		return
	_leaving = true
	overview = false
	focus = id
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	SceneRouter.warm(WorldBridge.assets_for(id))
	GameState.respawn_enemies()
	route = find_route(_pos, place_pos(id) + Vector2(0, 10))
	_dash_len = length_of(route)
	if _dash_len < ENTER_RANGE:
		enter(id)
		return
	_zoom_to(ZOOM_DASH, 0.5 + wait)
	var facing := _dir_of(sample(route, 12.0) - _pos)
	var tw := create_tween()
	tw.tween_interval(maxf(wait, 0.01))
	tw.tween_callback(Audio.play_sfx.bind(&"jump"))
	tw.set_parallel()
	tw.tween_property(_cam, "position", _pos, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in _heroes.size():
		var h := _heroes[i]
		tw.tween_property(h, "position", _pos, 0.3)
		tw.tween_property(h, "offset:y", -20.0, 0.14).set_delay(i * 0.04).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(h, "offset:y", -12.0, 0.12).set_delay(0.14 + i * 0.04).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void: h.frame = facing * h.hframes + RUN_FRAMES).set_delay(0.3)
	tw.chain().tween_callback(func() -> void:
		Audio.play_sfx(&"fast_travel")
		_overlay.rush_dir = (sample(route, 20.0) - _pos).normalized()
		_dashing = true)


func _dash(delta: float) -> void:
	_dash_time += delta * _haste
	var total := clampf(_dash_len / DASH_SPEED, 0.9, 2.2)
	var k := minf(_dash_time / total, 1.0)
	# Slow first steps, flat out in the middle, no braking before the gate.
	var eased := k * k * (1.9 - 0.9 * k)
	var before := _dashed
	_dashed = eased * _dash_len
	_walk += delta * (12.0 + 18.0 * k) * _haste
	var now := sample(route, _dashed)
	if now.distance_to(_pos) > 0.01:
		_overlay.rush_dir = _overlay.rush_dir.slerp((now - _pos).normalized(), 1.0 - exp(-10.0 * delta)).normalized()
	_pos = now
	_overlay.rush = minf(k * 4.0, 1.0)
	for i in _heroes.size():
		var h := _heroes[i]
		var d := maxf(_dashed - i * FOLLOW_GAP, 0.0)
		h.position = sample(route, d)
		var ahead := sample(route, d + 6.0) - h.position
		if ahead.length() > 0.5:
			h.frame = _dir_of(ahead) * h.hframes + RUN_FRAMES + int(_walk + i * 2) % 6
		if int(_dashed / 9.0) != int(before / 9.0) and d > 0.0:
			_ghost(h, i)
	_cam.position = (_pos + _overlay.rush_dir * 16.0).lerp(_cam.position, exp(-14.0 * delta))
	if k >= 1.0:
		_dashing = false
		enter(focus, true)


## Coloured echo of a running hero, and the dust under their feet.
func _ghost(h: Sprite2D, i: int) -> void:
	var g := Sprite2D.new()
	g.texture = h.texture
	g.hframes = h.hframes
	g.vframes = h.vframes
	g.frame = h.frame
	g.offset = h.offset
	g.position = h.position
	if _echo == null:
		_echo = ShaderMaterial.new()
		_echo.shader = load("res://game/world/shaders/echo.gdshader")
	g.material = _echo
	g.modulate = Color(WorldData.SPEAKERS[String(WorldBridge.walkers()[i])][1], 0.55)
	h.get_parent().add_child(g)
	h.get_parent().move_child(g, 0)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.26)
	tw.tween_callback(g.queue_free)
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(1.5, 1.5), Vector2(-1.5, 1.5)])
	p.color = Color(1, 1, 1, 0.8)
	p.position = h.position + Vector2(randf_range(-4, 4), 2)
	h.get_parent().add_child(p)
	var tp := p.create_tween().set_parallel()
	tp.tween_property(p, "position", p.position - _overlay.rush_dir * 8.0 + Vector2(0, randf_range(-7, -2)), 0.3)
	tp.tween_property(p, "scale", Vector2.ZERO, 0.3)
	tp.chain().tween_callback(p.queue_free)


## Dive into the city icon until its pixels fill the screen, then open the 3D scene.
func enter(id: StringName, running := false) -> void:
	_leaving = true
	focus = id
	WorldBridge.map_place = id
	SceneRouter.warm(WorldBridge.assets_for(id))
	Audio.play_sfx(&"map_zoom_in")
	create_tween().tween_property(_overlay, "rush", 0.0, 0.35)
	var gate := place_pos(id) + Vector2(0, 1)
	var target := place_pos(id) + Vector2(0, -8)
	for i in _heroes.size():
		var h := _heroes[i]
		var tw := create_tween()
		tw.tween_interval(i * (0.05 if running else 0.08))
		tw.tween_callback(func() -> void: h.frame = 3 * h.hframes + RUN_FRAMES + i % 6)
		tw.tween_property(h, "position", gate, 0.22)
		tw.parallel().tween_property(h, "scale", Vector2.ONE * 0.4, 0.22).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(h, "modulate:a", 0.0, 0.08).set_delay(0.16)
	# The zoom keeps moving while the curtain, which pauses the game, fades to the city's colour.
	process_mode = PROCESS_MODE_ALWAYS
	if _zoom_tween:
		_zoom_tween.kill()
	_cam.ignore_rotation = false
	var wait := 0.06 * _heroes.size() + 0.1
	var t := create_tween().set_parallel()
	t.tween_property(_cam, "position", target, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_cam, "zoom", Vector2.ONE * 104.0, 1.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN).set_delay(wait)
	t.tween_property(_cam, "rotation", 0.25, 1.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN).set_delay(wait)
	t.tween_callback(func() -> void:
		SceneRouter.curtain.flash = true
		WorldBridge.travel(id, "map")).set_delay(wait + 0.66)
