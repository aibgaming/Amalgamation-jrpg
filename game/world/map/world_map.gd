class_name WorldMap
extends Node
## Pixel-art overworld. The four heroes walk it in a 320x180 view, and entering a city
## dives the camera into its icon before the 3D scene opens from above.

const ART := "res://assets/environments/worldmap/"
const SPEED := 62.0
const ENTER_RANGE := 20.0
const SHRINK := 4

var hud: WorldHud
var near: StringName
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


func _ready() -> void:
	WorldBridge.sync_party()
	GameState.location = &""
	_mask = (load(ART + "walk_mask.png") as Texture2D).get_image()
	if _mask.is_compressed():
		_mask.decompress()
	_holder = SubViewportContainer.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.stretch = true
	_holder.stretch_shrink = SHRINK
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
	for id in WorldBridge.party():
		var path := ART + id + ".png"
		if not ResourceLoader.exists(path):
			continue
		var s := Sprite2D.new()
		s.texture = load(path)
		s.hframes = 4
		s.vframes = 4
		s.offset = Vector2(0, -10)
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
	hud = WorldHud.new()
	add_child(hud)
	hud.set_colors(Color("ffd400"), Color.WHITE)
	Audio.play_bgm(&"world_map")
	Audio.play_ambience(&"")
	Audio.play_sfx(&"map_zoom_out")
	_cam.zoom = Vector2.ONE * 5.0
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(_cam, "zoom", Vector2.ONE, 0.9)
	ScreenWipe.reveal(self)


static func place_pos(id: StringName) -> Vector2:
	var p := Db.location(id).map_position
	return Vector2(p[0], p[1])


## City names are drawn above the pixel view at full resolution so they stay readable.
func _marker(id: StringName) -> void:
	var l := Label.new()
	l.text = Db.location(id).name if WorldBridge.is_unlocked(id) else "???"
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color("0b0912"))
	l.add_theme_constant_override("outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(300, 34)
	_name_layer.add_child(l)
	_names[id] = l


func _place_names() -> void:
	var center := _cam.get_screen_center_position()
	var half := Vector2(_view.size) * 0.5
	for id: StringName in _names:
		var l: Label = _names[id]
		var p := (place_pos(id) + Vector2(0, 22) - center) * _cam.zoom + half
		l.position = p * SHRINK - Vector2(150, 0)
		l.modulate.a = clampf(2.0 - _cam.zoom.x, 0.0, 1.0)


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


func _process(delta: float) -> void:
	Menus.locked = busy()
	for c in _clouds:
		c.position.x = fmod(c.position.x + delta * 5.0 + 120.0, 1200.0) - 120.0
	var v := Vector2.ZERO if busy() else WorldBridge.move_vector()
	_move(v, delta)
	if not _leaving:
		_cam.position = _pos.lerp(_cam.position, exp(-8.0 * delta))
	_place_names()
	near = &""
	for id in WorldData.ORDER:
		if _pos.distance_to(place_pos(id) + Vector2(0, 10)) < ENTER_RANGE:
			near = id
	var prompt := ""
	if near != &"" and not busy():
		prompt = "Enter " + Db.location(near).name if WorldBridge.is_unlocked(near) else "The way is not open yet"
		hud.set_colors(WorldData.accent(near), Color.WHITE)
	hud.set_prompt(prompt)
	hud.set_objective("" if busy() else WorldBridge.objective())


func _move(v: Vector2, delta: float) -> void:
	var moving := v.length() > 0.15
	if moving:
		var step := v.limit_length(1.0) * SPEED * delta
		# slide along coasts and mountains one axis at a time
		if can_walk(_pos + Vector2(step.x, 0)):
			_pos.x += step.x
		if can_walk(_pos + Vector2(0, step.y)):
			_pos.y += step.y
		if absf(v.x) > absf(v.y):
			_dir = 1 if v.x < 0 else 2
		else:
			_dir = 3 if v.y < 0 else 0
		if int(_walk + delta * 8.0) % 2 == 0 and int(_walk) % 2 == 1:
			Audio.play_sfx(&"map_step", 0.5, 0.1)
		_walk += delta * 8.0
		if _trail[0].distance_to(_pos) > 1.0:
			_trail.push_front(_pos)
			_trail.resize(mini(_trail.size(), 64))
	for i in _heroes.size():
		var h := _heroes[i]
		var target := _pos if i == 0 else _trail[mini(i * 13, _trail.size() - 1)]
		var d := target - h.position
		var dir := _dir
		if i > 0 and d.length() > 0.3:
			dir = (1 if d.x < 0 else 2) if absf(d.x) > absf(d.y) else (3 if d.y < 0 else 0)
			h.set_meta("dir", dir)
		elif i > 0:
			dir = h.get_meta("dir", 0)
		h.position = h.position.lerp(target, 1.0 if i == 0 else 1.0 - exp(-14.0 * delta))
		h.frame = dir * 4 + (int(_walk + i) % 4 if moving else 0)


func _unhandled_input(event: InputEvent) -> void:
	if busy():
		return
	if event.is_action_pressed(&"map"):
		var m := FastTravelMenu.new()
		m.here = WorldBridge.map_place
		m.from_map = true
		add_child(m)
	elif WorldBridge.is_confirm(event) and near != &"" and WorldBridge.is_unlocked(near):
		get_viewport().set_input_as_handled()
		enter(near)


## Dive into the city icon until its pixels fill the screen, then open the 3D scene.
func enter(id: StringName) -> void:
	if _leaving:
		return
	_leaving = true
	WorldBridge.map_place = id
	Audio.play_sfx(&"map_zoom_in")
	var target := place_pos(id) + Vector2(0, -8)
	for i in _heroes.size():
		var tw := create_tween()
		tw.tween_interval(i * 0.06)
		tw.tween_property(_heroes[i], "position", place_pos(id) + Vector2(0, 2), 0.35)
		tw.parallel().tween_property(_heroes[i], "modulate:a", 0.0, 0.35)
	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(WorldData.accent(id), 0.0)
	var layer := CanvasLayer.new()
	layer.layer = 80
	layer.add_child(flash)
	add_child(layer)
	var t := create_tween()
	t.set_parallel()
	t.tween_property(_cam, "position", target, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_cam, "zoom", Vector2.ONE * 26.0, 1.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_property(_cam, "rotation", 0.25, 1.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_cam.ignore_rotation = false
	t.tween_property(flash, "color:a", 1.0, 0.3).set_delay(0.85)
	t.chain().tween_callback(WorldBridge.go.bind(id, "map"))
