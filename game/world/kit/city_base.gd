class_name CityBase
extends Node3D
## Shared behaviour for every town: lighting, player, people, travel points, story triggers.
## Subclasses override _look(), _build(), _people() and the layout variables.

var place: StringName = &"kilowatt"
var kit: WorldKit
## WorldExplorer in towns, the combat player in dungeons.
var player: CharacterBody3D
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
## Townsfolk bodies the crowd cycles through.
var crowd_kinds: Array = Townsfolk.KINDS
## [flag needed, flag that blocks it, scene id], checked whenever the field is idle.
var auto_scenes: Array = []
## Automatic scene id -> character who stands near the entrance while it plays.
var cast: Dictionary = {}

## Automatic scene id played with the camera on the leader's face.
var face_scene := ""
var _face_cam: Camera3D
var _face_move: Tween

## Only the view: no party, travel points or story. Set before adding to the tree.
var postcard := false

## What stands in the way of a close camera. Made on arrival, in towns only.
var sight: SightLines
## The close view of whoever the leader is talking to.
var talk_cam: TalkCamera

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
	if postcard:
		kit = WorldKit.new(self, hash(place))
		_environment(_look())
		_build()
		kit.commit()
		_people()
		_crowd()
		set_process_unhandled_input(false)
		return
	if place == &"kilowatt":
		WorldBridge.start_story()
	WorldBridge.sync_party()
	kit = WorldKit.new(self, hash(place))
	_environment(_look())
	_build()
	_bounds_floor()
	kit.commit()
	_post_box()
	_people()
	_gate()
	_dungeon_door()
	_crowd()
	_spawn_player()
	if player is WorldExplorer:
		sight = SightLines.new(self)
	_face_leader()
	hud = WorldHud.new()
	add_child(hud)
	hud.set_colors(info()["accent"], info()["second"])
	hud.show_title(Db.location(place).name, info()["tag"])
	WorldBridge.set_flag("visited_" + place)
	GameState.location = place
	Audio.play_bgm(Db.location(place).bgm)
	Audio.play_ambience(info().get("ambience", &""))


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
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)
	sun.look_at_from_position(d * 50.0, Vector3.ZERO)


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


## Flat strip of the "path" material through a list of points.
func path(points: Array, width: float, mat := "path", y := 0.03) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i] + Vector3.UP * y
		var b: Vector3 = points[i + 1] + Vector3.UP * y
		var s := (b - a).normalized().cross(Vector3.UP) * width * 0.5
		kit.quad(mat, a - s, a + s, b + s, b - s, Color.WHITE)
		kit.cyl(mat, points[i + 1] + Vector3.UP * (y - 0.02), width * 0.5, width * 0.5, 0.021, Color.WHITE, 14)


func foliage_material(root_col: Color, tip: Color, sway := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/foliage.gdshader")
	m.set_shader_parameter("root_color", root_col)
	m.set_shader_parameter("tip_color", tip)
	m.set_shader_parameter("sway", sway)
	return m


func drift(amount: int, extents: Vector3, at: Vector3, col: Color, size: float, velocity: Vector3, life := 8.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.visibility_aabb = AABB(-extents * 2.0, extents * 4.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = velocity.normalized()
	pm.spread = 25.0
	pm.initial_velocity_min = velocity.length() * 0.6
	pm.initial_velocity_max = velocity.length() * 1.3
	pm.gravity = Vector3.ZERO
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	q.material = m
	p.draw_pass_1 = q
	p.position = at
	add_child(p)
	return p


func add_item(pos: Vector3, prompt: String, on_use: Callable, radius := 2.6) -> WorldInteractable:
	var it := WorldInteractable.new()
	it.position = pos
	it.prompt = prompt
	it.radius = radius
	if on_use.is_valid():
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
	it.figure = WorldFigure.make(id, look, hash(label))
	it.figure.rotation.y = yaw
	it.add_child(it.figure)
	it.used.connect(func() -> void: _talk(it, hide_if))
	add_child(it)
	_items.append(it)


func _talk(it: WorldInteractable, hide_if: String) -> void:
	var label := it.prompt.trim_prefix("Talk to ")
	var to := player.global_position - it.global_position
	turn(it.figure, to)
	it.figure.acting = "talk"
	var box := play_scene(it.current_scene(), func() -> void:
		it.figure.acting = ""
		if hide_if != "" and WorldBridge.flag(hide_if):
			_items.erase(it)
			it.queue_free()
		_open_shop(label)
		if talk_cam == null:
			return
		# A shop opens over the keeper, and the view goes back once it closes.
		if Menus.shop:
			Menus.shop_closed.connect(talk_cam.release, CONNECT_ONE_SHOT)
		else:
			talk_cam.release())
	if box == null or player is not WorldExplorer:
		return
	turn(player.figure, -to)
	_give_room(it.global_position)
	# Heroes and Elin have a live portrait instead.
	if not SpeakerStage.has_model(it.figure.id):
		if is_instance_valid(talk_cam):
			talk_cam.queue_free()
		talk_cam = TalkCamera.start(self, it.figure, label, box)


func turn(f: WorldFigure, dir: Vector3) -> void:
	f.create_tween().tween_property(f, "rotation:y", f.rotation.y + angle_difference(f.rotation.y, atan2(-dir.x, -dir.z)), 0.25)


## Steps the leader back from someone they stand too close to.
func _give_room(from: Vector3) -> void:
	var gap := player.global_position - from
	gap.y = 0.0
	if gap.length() >= TalkCamera.ROOM - 0.15:
		return
	var out := gap.normalized() if gap.length() > 0.05 else Basis(Vector3.UP, player.yaw).z
	var leader := player
	leader.create_tween().set_trans(Tween.TRANS_SINE).tween_property(leader, "global_position", leader._beside(leader.global_position, out * (TalkCamera.ROOM - gap.length())), 0.35)


func _open_shop(keeper: String) -> void:
	if not WorldData.SHOPS.has(keeper):
		return
	var shop: Array = WorldData.SHOPS[keeper]
	var stock: Array[StringName] = []
	stock.assign(shop[1])
	Menus.locked = false
	Menus.open_shop(shop[0], stock)


func play_scene(id: String, after := Callable()) -> DialogueBox:
	var d := DialogueBox.play(self, id)
	if d == null:
		return null
	var before := WorldBridge.party().size()
	d.finished.connect(func(_s: String) -> void:
		if after.is_valid():
			after.call()
		if WorldBridge.party().size() != before:
			_respawn_party())
	return d


## Opens on the leader's face if their first scene here is still to come.
func _face_leader() -> void:
	for a: Array in auto_scenes:
		if a[2] == face_scene and player is WorldExplorer and WorldBridge.flag(a[0]) and not WorldBridge.flag(a[1]):
			_face_cam = Camera3D.new()
			_face_cam.add_to_group("close_up")
			_face_cam.fov = 38.0
			_face_cam.far = 600.0
			WorldExplorer.add_ink(_face_cam)
			add_child(_face_cam)
			var ahead := Basis(Vector3.UP, player.yaw)
			var look := player.global_position + ahead * Vector3(0.1, 1.33, 0)
			_face_move = create_tween()
			_face_move.tween_method(func(k: float) -> void:
				_face_cam.look_at_from_position(player.global_position + ahead * Vector3(lerpf(-1.3, -0.55, k), lerpf(1.0, 1.4, k), lerpf(-3.2, -1.75, k)), look),
				0.0, 1.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_face_cam.make_current()


## Swings round behind the leader and hands over to the player.
func _release_face() -> void:
	if not is_instance_valid(_face_cam):
		return
	_face_move.kill()
	var cam := _face_cam
	_face_cam = null
	var from := cam.global_transform
	var centre := player.global_position + Vector3.UP * 1.45
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(player):
			return
		var to: Transform3D = player.camera.global_transform
		# Round the side of the leader, not through them.
		var a := from.origin - centre
		var b := to.origin - centre
		var angle := lerp_angle(atan2(a.x, a.z), atan2(b.x, b.z), k)
		var out := lerpf(Vector2(a.x, a.z).length(), Vector2(b.x, b.z).length(), k)
		cam.fov = lerpf(38.0, player.camera.fov, k)
		var at := centre + Vector3(sin(angle) * out, lerpf(a.y, b.y, k), cos(angle) * out)
		cam.look_at_from_position(at, (from.origin - from.basis.z * 2.5).lerp(to.origin - to.basis.z * b.length(), k)),
		0.0, 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(player):
			player.camera.make_current()
		cam.queue_free())


func _play_auto(id: String) -> void:
	if id == face_scene:
		play_scene(id, _release_face)
		for box in get_tree().get_nodes_in_group("world_modal"):
			if box is DialogueBox and is_instance_valid(_face_cam):
				box.on_camera = WorldBridge.party()[0]
		return
	if not cast.has(id):
		play_scene(id)
		return
	var ahead := Basis(Vector3.UP, spawn_yaw)
	var f := WorldFigure.make(cast[id])
	f.position = spawn + ahead * Vector3(1.1, -0.1, -3.4)
	add_child(f)
	f.look_at(Vector3(player.global_position.x, f.global_position.y, player.global_position.z))
	play_scene(id, func() -> void:
		var tw := f.create_tween()
		tw.tween_method(f.visual.set_dissolve, 0.0, 1.0, 0.7)
		tw.tween_callback(f.queue_free))


func _respawn_party() -> void:
	if player is not WorldExplorer:
		return
	var at := player.global_position
	var y: float = player.yaw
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
	add_item(post_pos, "Night Post: rest and fast travel", func() -> void:
		rest()
		_open_travel())


## Night Post stops heal the party, bring enemies back and autosave.
func rest() -> void:
	GameState.restore_party()
	GameState.respawn_enemies()
	var saved := SaveManager.save(0)
	Audio.play_sfx(&"checkpoint")
	hud.notice("Rested. Progress saved." if saved else "Rested.")


func _open_travel() -> void:
	var m := FastTravelMenu.new()
	m.here = place
	add_child(m)


func _gate() -> void:
	add_item(gate_pos, "Leave for the world map", func() -> void: leave(WorldBridge.travel_map.bind(place)), 4.0)


func _dungeon_door() -> void:
	var target: StringName = info()["dungeon"]
	if target == &"":
		return
	add_item(dungeon_pos, "Enter " + Db.location(target).name, func() -> void:
		if WorldBridge.flag(dungeon_flag):
			leave(WorldBridge.travel.bind(target, "entrance"))
		else:
			play_scene(place + "_locked"), 4.0)


func _crowd() -> void:
	for i in crowd_paths.size():
		var path: Array = crowd_paths[i]
		var look: Dictionary = crowd_looks[i % crowd_looks.size()].duplicate() if not crowd_looks.is_empty() else {}
		look["kind"] = crowd_kinds[i % crowd_kinds.size()]
		if i >= crowd_looks.size():
			# Same clothes palette, different person.
			look.erase("skin")
			look.erase("hair")
		var f := WorldFigure.make("", look, i)
		add_child(f)
		# Start at the point furthest from where the party arrives.
		var from := 0
		for k in path.size():
			if path[k].distance_to(_arrival_at()) > path[from].distance_to(_arrival_at()):
				from = k
		f.position = path[from]
		_walkers.append({"fig": f, "path": path, "i": (from + 1) % path.size(), "speed": 1.1 + (i % 4) * 0.25, "wait": 0.0})


func _arrival_at() -> Vector3:
	match WorldBridge.arrival:
		"dungeon":
			return dungeon_exit
		"post":
			return post_pos + Basis(Vector3.UP, post_yaw) * Vector3(0, 0.1, 2.2)
	return spawn


func _spawn_player() -> void:
	player = WorldExplorer.new()
	var y := spawn_yaw
	if WorldBridge.arrival == "dungeon":
		y = spawn_yaw + PI
	elif WorldBridge.arrival == "post":
		y = post_yaw + PI
	player.position = _arrival_at()
	add_child(player)
	player.face(y)
	if WorldBridge.arrival == "map":
		player.swoop_in()
		PixelArrival.play(self, info()["accent"])


func leave(then: Callable) -> void:
	if _leaving or SceneRouter.travelling:
		return
	_leaving = true
	_freeze(true)
	then.call()


func _freeze(on: bool) -> void:
	if player is WorldExplorer:
		player.frozen = on
	else:
		player.set("input_enabled", not on)


func _exit_tree() -> void:
	Menus.locked = false


func busy() -> bool:
	return _leaving or not get_tree().get_nodes_in_group("world_modal").is_empty()


func _process(delta: float) -> void:
	_animate(delta)
	_move_crowd(delta)
	if postcard:
		return
	var b := busy()
	Menus.locked = b
	if is_instance_valid(player):
		_freeze(b)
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
					_play_auto(a[2])
					break
	hud.set_prompt(_current.prompt if _current else "")
	hud.set_objective(WorldBridge.objective() if not b else "")


func _unhandled_input(event: InputEvent) -> void:
	if busy():
		return
	if _current and WorldBridge.is_confirm(event):
		get_viewport().set_input_as_handled()
		_current.used.emit()
	elif event.is_action_pressed(&"map"):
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
		# Step aside for the party instead of stopping in its way.
		var aside := 0.0
		if player:
			var gap := f.to_local(player.global_position)
			aside = (-1.0 if gap.x >= 0.0 else 1.0) * (1.0 - smoothstep(1.2, 4.0, gap.length()))
		f.visual.position.x = lerpf(f.visual.position.x, aside, 1.0 - exp(-5.0 * delta))
		if to.length() < 0.2:
			w["i"] = (w["i"] + 1) % path.size()
			if randf() < 0.35:
				w["wait"] = randf_range(1.0, 5.0)
			continue
		f.position += to.normalized() * minf(w["speed"] * delta, to.length())
		f.speed = w["speed"]
		f.rotation.y = lerp_angle(f.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 6.0))
