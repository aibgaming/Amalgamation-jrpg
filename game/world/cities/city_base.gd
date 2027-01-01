class_name CityBase
extends Node3D
## Shared behaviour for every town: lighting, player, people, travel points, story triggers.
## Subclasses override _look(), _build(), _people() and the layout variables.

var place := "kilowatt"
var kit: WorldKit
var player: WorldExplorer
var hud: WorldHud
var spawn := Vector3(0, 0.1, 50)
var spawn_yaw := 0.0
var gate_pos := Vector3(0, 0, 58)
var post_pos := Vector3(5, 0, 46)
var post_yaw := 0.0
var dungeon_pos := Vector3(0, 0, -50)
var dungeon_exit := Vector3(0, 0.1, -44)
var dungeon_flag := ""
var crowd_paths: Array = []
var crowd_looks: Array = []
## [flag needed, flag that blocks it, scene id], checked whenever the field is idle.
var auto_scenes: Array = []

var _items: Array[WorldInteractable] = []
var _walkers: Array = []
var _current: WorldInteractable
var _leaving := false


func _look() -> Dictionary:
	return {}


func _build() -> void:
	pass


func _people() -> void:
	pass


func _animate(_delta: float) -> void:
	pass


func info() -> Dictionary:
	return WorldData.PLACES[place]


func _ready() -> void:
	kit = WorldKit.new(self, hash(place))
	_environment(_look())
	_build()
	kit.commit()
	_bounds_floor()
	_post_box()
	_people()
	_gate()
	_dungeon_door()
	_crowd()
	_spawn_player()
	hud = WorldHud.new()
	add_child(hud)
	hud.set_colors(info()["accent"], info()["second"])
	hud.show_title(info()["name"], info()["tag"])
	WorldBridge.set_flag("visited_" + place)
	WorldBridge.music(place)
	ScreenWipe.reveal(self)


func _environment(l: Dictionary) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://game/world/shaders/sky.gdshader")
	for k: String in l.get("sky", {}):
		sm.set_shader_parameter(k, l["sky"][k])
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = l.get("ambient", Color("6a5acd"))
	env.ambient_light_energy = l.get("ambient_energy", 0.7)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = l.get("glow", 0.6)
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = l.get("glow_threshold", 0.95)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = l.get("fog", Color("3a1a5a"))
	env.fog_depth_begin = l.get("fog_begin", 40.0)
	env.fog_depth_end = l.get("fog_end", 220.0)
	env.fog_density = l.get("fog_amount", 0.8)
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = l.get("saturation", 1.12)
	env.adjustment_contrast = 1.05
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = l.get("sun", Color("b0a0ff"))
	sun.light_energy = l.get("sun_energy", 0.9)
	var d: Vector3 = l.get("sun_dir", Vector3(0.5, 0.8, 0.4))
	sun.look_at_from_position(d * 50.0, Vector3.ZERO)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)


func _bounds_floor() -> void:
	kit.collider(Vector3(0, -0.5, 0), Vector3(400, 1, 400))


## Invisible walls around the walkable area.
func bounds(x0: float, z0: float, x1: float, z1: float) -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	kit.collider(Vector3(x0 - 0.5, 5, cz), Vector3(1, 10, z1 - z0))
	kit.collider(Vector3(x1 + 0.5, 5, cz), Vector3(1, 10, z1 - z0))
	kit.collider(Vector3(cx, 5, z0 - 0.5), Vector3(x1 - x0, 10, 1))
	kit.collider(Vector3(cx, 5, z1 + 0.5), Vector3(x1 - x0, 10, 1))


func ground(shader_params: Dictionary, size := 400.0, y := 0.0) -> void:
	kit.add_material("ground", "ground", shader_params)
	var s := size * 0.5
	kit.quad("ground", Vector3(-s, y, s), Vector3(s, y, s), Vector3(s, y, -s), Vector3(-s, y, -s), Color.WHITE)


func add_item(pos: Vector3, prompt: String, on_use: Callable, radius := 2.6) -> WorldInteractable:
	var it := WorldInteractable.new()
	it.position = pos
	it.prompt = prompt
	it.radius = radius
	it.used.connect(on_use)
	add_child(it)
	_items.append(it)
	return it


## talk: Array of [flag, scene]; last satisfied wins. hide_if removes the person once a flag is set.
func person(id: String, pos: Vector3, yaw: float, label: String, talk: Array, look := {}, hide_if := "") -> void:
	if hide_if != "" and WorldBridge.flag(hide_if):
		return
	var it := WorldInteractable.new()
	it.position = pos
	it.prompt = "Talk to " + label
	it.talk = talk
	it.figure = WorldFigure.make(id, look)
	it.figure.rotation.y = yaw
	it.add_child(it.figure)
	it.used.connect(func() -> void: _talk(it, hide_if))
	add_child(it)
	_items.append(it)


func _talk(it: WorldInteractable, hide_if: String) -> void:
	var to := player.global_position - it.global_position
	create_tween().tween_property(it.figure, "rotation:y", it.figure.rotation.y + angle_difference(it.figure.rotation.y, atan2(-to.x, -to.z)), 0.25)
	play_scene(it.current_scene(), func() -> void:
		if hide_if != "" and WorldBridge.flag(hide_if):
			_items.erase(it)
			it.queue_free())


func play_scene(id: String, after := Callable()) -> void:
	var d := DialogueBox.play(self, id)
	if d == null:
		return
	var before := WorldBridge.party().size()
	d.finished.connect(func(_s: String) -> void:
		if after.is_valid():
			after.call()
		if WorldBridge.party().size() > before:
			_respawn_party())


func _respawn_party() -> void:
	var at := player.global_position
	var y := player.yaw
	player.queue_free()
	player = WorldExplorer.new()
	player.position = at
	add_child(player)
	player.face(y)


func _post_box() -> void:
	var root := Node3D.new()
	root.position = post_pos
	root.rotation.y = post_yaw
	add_child(root)
	var k := WorldKit.new(root)
	var acc: Color = info()["accent"]
	k.box("toon", Vector3.ZERO, Vector3(1.5, 0.15, 1.1), Color("15121f"))
	k.box("toon", Vector3(0, 0.15, 0), Vector3(1.1, 1.9, 0.75), Color("ffd400"), 0.0, true)
	k.box("toon", Vector3(0, 2.05, 0), Vector3(1.25, 0.18, 0.9), Color("15121f"))
	k.box("glow", Vector3(0, 1.35, 0.38), Vector3(0.7, 0.09, 0.03), acc)
	k.box("toon", Vector3(0, 0.45, 0.38), Vector3(0.8, 0.6, 0.03), Color("15121f"))
	k.beam("toon", Vector3(0.3, 2.2, 0), Vector3(0.3, 3.4, 0), 0.06, Color("15121f"))
	k.box("glow", Vector3(-0.1, 2.85, 0), Vector3(0.75, 0.45, 0.05), Color("ffd400"))
	k.label("NIGHT POST", Vector3(0, 1.72, 0.385), 0, 0.2, Color("15121f"))
	k.light(Vector3(0, 2.4, 1.2), Color("ffd400"), 1.2, 6.0)
	k.commit()
	add_item(post_pos, "Night Post: fast travel", func() -> void: _open_travel())


func _open_travel() -> void:
	var m := FastTravelMenu.new()
	m.here = place
	add_child(m)


func _gate() -> void:
	add_item(gate_pos, "Leave for the world map", func() -> void: leave(WorldData.WORLD_MAP, place), 4.0)


func _dungeon_door() -> void:
	var target: String = info()["dungeon"]
	if target == "":
		return
	add_item(dungeon_pos, "Enter " + info()["dungeon_name"], func() -> void:
		if WorldBridge.flag(dungeon_flag):
			leave(target, "entrance")
		else:
			play_scene(place + "_locked"), 4.0)


func _crowd() -> void:
	for i in crowd_paths.size():
		var path: Array = crowd_paths[i]
		var look: Dictionary = crowd_looks[i % crowd_looks.size()] if not crowd_looks.is_empty() else {}
		var f := WorldFigure.make("", look)
		add_child(f)
		f.position = path[0]
		_walkers.append({"fig": f, "path": path, "i": 1, "speed": 1.1 + (i % 4) * 0.25, "wait": 0.0})


func _spawn_player() -> void:
	player = WorldExplorer.new()
	var at := spawn
	var y := spawn_yaw
	if WorldBridge.arrival == "dungeon":
		at = dungeon_exit
		y = spawn_yaw + PI
	elif WorldBridge.arrival == "post":
		at = post_pos + Basis(Vector3.UP, post_yaw) * Vector3(0, 0.1, 2.2)
		y = post_yaw + PI
	player.position = at
	add_child(player)
	player.face(y)
	if WorldBridge.arrival == "map":
		player.swoop_in()


func leave(scene: String, arrival: String) -> void:
	if _leaving:
		return
	_leaving = true
	player.frozen = true
	ScreenWipe.cover(self, info()["accent"], func() -> void: WorldBridge.go(scene, arrival))


func busy() -> bool:
	return _leaving or not get_tree().get_nodes_in_group("world_modal").is_empty()


func _process(delta: float) -> void:
	_animate(delta)
	_move_crowd(delta)
	var b := busy()
	if is_instance_valid(player):
		player.frozen = b
	_current = null
	if not b and player:
		var best := INF
		for it in _items:
			var d := it.global_position.distance_to(player.global_position)
			if it.enabled and d < it.radius and d < best:
				best = d
				_current = it
		if not hud.title_showing():
			for a: Array in auto_scenes:
				if WorldBridge.flag(a[0]) and not WorldBridge.flag(a[1]):
					play_scene(a[2])
					break
	hud.set_prompt(_current.prompt if _current else "")
	hud.set_objective(WorldBridge.objective() if not b else "")


func _unhandled_input(event: InputEvent) -> void:
	if busy():
		return
	if _current and WorldBridge.is_confirm(event):
		get_viewport().set_input_as_handled()
		_current.used.emit()
	elif WorldBridge.pressed(event, "map"):
		_open_travel()


func _move_crowd(delta: float) -> void:
	for w: Dictionary in _walkers:
		var f: WorldFigure = w["fig"]
		if w["wait"] > 0.0:
			w["wait"] -= delta
			f.speed = 0.0
			continue
		var path: Array = w["path"]
		var to: Vector3 = path[w["i"]] - f.position
		if player and player.global_position.distance_to(f.global_position) < 1.1:
			f.speed = 0.0
			continue
		if to.length() < 0.2:
			w["i"] = (w["i"] + 1) % path.size()
			if randf() < 0.35:
				w["wait"] = randf_range(1.0, 5.0)
			continue
		f.position += to.normalized() * minf(w["speed"] * delta, to.length())
		f.speed = w["speed"]
		f.rotation.y = lerp_angle(f.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 6.0))
