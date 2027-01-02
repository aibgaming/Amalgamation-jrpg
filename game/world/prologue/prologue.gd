class_name Prologue
extends StoryReel
## A new game opens here: the night of the Merge, those it joined, those it left over, then
## twenty-two years later Ivo and the last parcel of the night. Ends in Kilowatt.

const PATH := "res://game/world/prologue/prologue.tscn"
const PAIRS := [
	{"kind": "coat", "a": "e04a6a", "b": "3a7ad8", "x": -1.9, "late": 0.0},
	{"kind": "worker", "a": "f0a83a", "b": "3ab08a", "x": 0.0, "late": 0.5},
	{"kind": "dress", "a": "5fbf3a", "b": "b85ad8", "x": 1.9, "late": 1.0},
]

var _skies: PrologueSkies
var _parcel: PrologueParcel
var _stage: Node3D


func _ready() -> void:
	WorldBridge.start_story()
	_skies = PrologueSkies.new()
	top.add_child(_skies)
	_parcel = PrologueParcel.new()
	top.add_child(_parcel)
	Audio.play_ambience(&"amb_seam")
	Audio.play_bgm(&"story_tension")
	super()
	art.accent = Color("8a5cff")
	art.skip_note = "Press again to skip the prologue"


func _finish() -> void:
	SceneRouter.travel_to(&"kilowatt", WorldData.accent(&"kilowatt"), WorldBridge.assets_for(&"kilowatt"))


func _run() -> void:
	for step: Callable in [_four_skies, _joined, _left_over, _courier]:
		await step.call()
		if _leaving:
			return
	leave()


func _four_skies() -> void:
	phase = "skies"
	await art.cover("")
	await art.uncover()
	art.say("There used to be more than one world.")
	await _wait(4.6)
	if _leaving:
		return
	art.say("")
	var tw := create_tween()
	tw.tween_property(_skies, "merge", 1.0, 1.5)
	await tw.finished
	Audio.play_sfx(&"slam")
	_skies.flash = 1.0
	art.say("Then, one night at 02:17, there was only this one.")
	await _wait(4.2)
	art.say("")


func _joined() -> void:
	phase = "joined"
	await art.cover("")
	_skies.queue_free()
	if _leaving:
		return
	_build_stage()
	_camera.make_current()
	_move = _new_move()
	_move.tween_method(func(k: float) -> void: _camera.look_at_from_position(Vector3(lerpf(-1.4, 0.7, k), lerpf(1.0, 1.5, k), lerpf(6.0, 4.9, k)), Vector3(0, 0.72, 0)), 0.0, 1.0, 8.0).set_trans(Tween.TRANS_SINE)
	for p: Dictionary in PAIRS:
		_meet(p)
	await art.uncover()
	art.say("People met whoever they might have been.")
	await _wait(3.3)
	if _leaving:
		return
	art.say("Most of them became one person.")
	await _wait(3.3)
	art.say("")


## Two versions of somebody walk into each other, and one stays.
func _meet(p: Dictionary) -> void:
	var at := Vector3(p["x"], 0, -absf(p["x"]) * 0.35)
	var two: Array[WorldFigure] = []
	for s: float in [-1.0, 1.0]:
		var f := WorldFigure.make("", {"kind": p["kind"], "coat": p["a"] if s < 0.0 else p["b"], "trim": p["b"] if s < 0.0 else p["a"], "skin": "d09a70", "hair": "2a2230", "h": 1.0}, 3)
		f.position = at + Vector3(s * 1.7, 0, s * 0.5)
		f.rotation.y = atan2(s * 1.7, s * 0.5)
		_stage.add_child(f)
		two.append(f)
	# Tied to the figure, so clicking on to the next scene ends it.
	var tw := two[0].create_tween()
	tw.tween_interval(0.8 + p["late"])
	tw.tween_callback(func() -> void:
		for f in two:
			f.speed = 0.9)
	tw.tween_method(func(k: float) -> void:
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			two[i].position = at + Vector3(s * 1.7, 0, s * 0.5) * (1.0 - k), 0.0, 1.0, 2.4)
	tw.tween_callback(func() -> void:
		two[0].speed = 0.0
		Audio.play_sfx(&"light", 0.7)
		_burst(at))
	tw.tween_method(two[1].visual.set_dissolve, 0.0, 1.0, 0.5)
	tw.parallel().tween_property(two[0], "rotation:y", PI, 0.7).set_trans(Tween.TRANS_SINE)


func _burst(at: Vector3) -> void:
	var beam := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.5
	m.bottom_radius = 0.5
	m.height = 9.0
	m.cap_top = false
	beam.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color("d8c0ff")
	beam.material_override = mat
	beam.position = at + Vector3.UP * 4.5
	_stage.add_child(beam)
	var tw := beam.create_tween().set_parallel()
	tw.tween_property(beam, "scale", Vector3(0.05, 1, 0.05), 0.9).from(Vector3(1.5, 1, 1.5)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(beam.queue_free)


func _left_over() -> void:
	phase = "left"
	await art.cover("")
	if _leaving:
		return
	for n in _stage.get_children():
		if n is WorldFigure:
			n.queue_free()
	var f := WorldFigure.make("", {"kind": "hoodie", "coat": "6a6a80", "trim": "9a94b0", "skin": "c89a78", "hair": "3a3038", "h": 1.0, "pose": "look"}, 5)
	f.rotation.y = PI + 0.35
	_stage.add_child(f)
	var stray := Assets.enemy_model(&"stray")
	stray.rotation.y = PI + 0.35
	_stage.add_child(stray)
	stray.call("play", &"idle")
	stray.call("set_dissolve", 1.0)
	_move = _new_move()
	_move.tween_method(func(k: float) -> void: _camera.look_at_from_position(Vector3(lerpf(1.6, 0.5, k), lerpf(2.2, 1.35, k), lerpf(4.8, 2.7, k)), Vector3(0, lerpf(0.75, 1.2, k), 0)), 0.0, 1.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var turn := f.create_tween()
	turn.tween_interval(3.6)
	turn.tween_callback(Audio.play_sfx.bind(&"dark"))
	turn.tween_method(f.visual.set_dissolve, 0.0, 1.0, 0.9)
	turn.parallel().tween_method(stray.set_dissolve, 1.0, 0.0, 0.9).set_delay(0.25)
	await art.uncover()
	art.say("Some had nobody to meet.")
	await _wait(3.4)
	if _leaving:
		return
	art.say("They were left over. We call them Remnants.")
	await _wait(3.4)
	art.say("")


func _courier() -> void:
	phase = "courier"
	Audio.stop_bgm(1.5)
	art.accent = WorldData.accent(&"kilowatt")
	await art.cover("22 years later")
	if _leaving:
		return
	_move.kill()
	_stage.queue_free()
	await _open_place(&"kilowatt")
	Audio.play_ambience(&"amb_rain")
	var ivo := WorldFigure.make("ivo")
	ivo.visual.set_weapon("none")
	_place.add_child(ivo)
	_give_parcel(ivo)
	var from := Vector3(0.6, 0, 20)
	ivo.position = from
	ivo.rotation.y = PI
	ivo.speed = 2.0
	_move = _new_move()
	_move.tween_method(func(k: float) -> void:
		ivo.position = from + Vector3(0, 0, 8.0 * k)
		_camera.look_at_from_position(Vector3(lerpf(-1.9, -1.35, k), lerpf(0.5, 1.5, k), 31.2), ivo.position + Vector3(0.55 * k, lerpf(1.1, 1.5, k), 0)), 0.0, 1.0, 4.0)
	_move.tween_callback(func() -> void: ivo.speed = 0.0)
	_move.tween_property(_camera, "fov", 36.0, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await art.uncover()
	art.say("Kilowatt. It rains here most nights.")
	await _wait(4.0)
	if _leaving:
		return
	art.say("")
	_parcel.show_it = true
	Audio.play_sfx(&"ui_page")
	await _wait(4.0)


func _give_parcel(who: WorldFigure) -> void:
	var held := Node3D.new()
	who.visual.socket("hand_l").add_child(held)
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.24, 0.32)
	var mi := MeshInstance3D.new()
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("b98a58")
	mi.material_override = mat
	mi.position = Vector3(0, -0.16, 0)
	held.add_child(mi)


## An empty violet place with no horizon.
func _build_stage() -> void:
	_stage = Node3D.new()
	add_child(_stage)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://game/world/shaders/sky.gdshader")
	for k: Array in [["top", Color("120a38")], ["mid", Color("5a30c0")], ["horizon", Color("e8d8ff")], ["cloud_amount", 0.35], ["cloud_color", Color("b8a0ff")], ["stars", 1.0], ["disc_size", 0.0]]:
		sm.set_shader_parameter(k[0], k[1])
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8a8ff")
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("e8d8ff")
	env.fog_depth_begin = 12.0
	env.fog_depth_end = 46.0
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	_stage.add_child(sun)
	var kit := WorldKit.new(_stage, 11)
	kit.box("toon", Vector3(0, -0.2, -20), Vector3(140, 0.2, 90), Color("a894e8"))
	for i in 26:
		var a := TAU * i / 26.0
		var d := kit.rng.randf_range(13.0, 30.0)
		kit.cyl("toon", Vector3(cos(a) * d, -0.1, sin(a) * d - 8.0), kit.rng.randf_range(0.5, 1.4), 0.0, kit.rng.randf_range(2.0, 9.0), Color("7a5cd8").lightened(kit.rng.randf_range(0.0, 0.3)), 5)
	kit.commit()
