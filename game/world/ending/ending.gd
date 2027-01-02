class_name Ending
extends Node
## After the last fight: the four cities mend, everybody sits down at Bram's table, then the
## credits. Confirm moves on, cancel twice skips everything. Ends on the world map.

const PATH := "res://game/world/ending/ending.tscn"
const CITIES: Array[StringName] = [&"kilowatt", &"windrow", &"ochre", &"undertow"]
const LINES := {
	&"kilowatt": "The night shift clocks off. All of it.",
	&"windrow": "Somebody hangs a lamp in the empty house, and minds it.",
	&"ochre": "The glass cools at its own speed. Nobody hurries it.",
	&"undertow": "The ferry sails at nine and arrives at ten.",
}
## Camera start, camera end and what it looks at, for each city.
const SHOTS := {
	&"kilowatt": [Vector3(-2.5, 1.6, 40), Vector3(2.5, 5.5, 31), Vector3(0, 8, -20)],
	&"windrow": [Vector3(4, 2.0, 46), Vector3(-2, 5.5, 37), Vector3(0, 3.5, -10)],
	&"ochre": [Vector3(-2, 1.8, 42), Vector3(1.5, 5.5, 32), Vector3(0, 6, -20)],
	&"undertow": [Vector3(3, 2.2, 44), Vector3(-4, 7.5, 36), Vector3(0, 3, -20)],
}
const TABLE := Vector3(31.8, 0, 48.0)
## Who sits where: [metres along the table, metres behind it, turn].
const SEATS := {
	"bram": [-2.25, -0.1, -PI / 2 - 0.5], "samira": [-1.3, -0.95, PI], "ivo": [-0.43, -0.95, PI],
	"ovi": [0.43, -0.95, PI], "elin": [1.3, -0.95, PI], "maren": [2.25, -0.1, PI / 2 + 0.5],
}
const SKIP_WINDOW := 2.5

signal stepped

var art: EndingArt
var credits: EndingCredits
var phase := ""
var _place: CityBase
var _camera: Camera3D
var _mend: ColorRect
var _mat: ShaderMaterial
var _move: Tween
var _asked := 0.0
var _leaving := false
var _timer: SceneTreeTimer


func _ready() -> void:
	Audio.play_bgm(&"story_epilogue")
	Audio.play_ambience(&"")
	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.far = 600.0
	add_child(_camera)
	WorldExplorer.add_ink(_camera)
	var tear := CanvasLayer.new()
	tear.layer = 5
	add_child(tear)
	_mend = ColorRect.new()
	_mend.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://game/world/ending/mend.gdshader")
	_mend.material = _mat
	tear.add_child(_mend)
	var top := CanvasLayer.new()
	top.layer = 30
	add_child(top)
	credits = EndingCredits.new()
	credits.hide()
	top.add_child(credits)
	art = EndingArt.new()
	top.add_child(art)
	_run()


func _exit_tree() -> void:
	Menus.locked = false


func _process(delta: float) -> void:
	Menus.locked = true
	_asked = maxf(0.0, _asked - delta)
	art.skip_asked = _asked > 0.0
	_mat.set_shader_parameter("clock", Time.get_ticks_msec() * 0.001)


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or SceneRouter.travelling:
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if WorldBridge.is_cancel(event):
		get_viewport().set_input_as_handled()
		if _asked > 0.0:
			leave()
		else:
			_asked = SKIP_WINDOW
			Audio.play_sfx(&"ui_move")
	elif click or WorldBridge.is_confirm(event):
		get_viewport().set_input_as_handled()
		stepped.emit()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	WorldBridge.travel_map(&"seam")


func _run() -> void:
	for id in CITIES:
		await _city(id)
		if _leaving:
			return
	await _supper()
	if _leaving:
		return
	phase = "credits"
	credits.start()
	await art.uncover()
	while credits.page < credits.pages.size() - 1:
		await _wait(credits.pages[credits.page].get("time", 5.5))
		if _leaving:
			return
		credits.turn()
	phase = "end"
	await stepped
	Audio.play_sfx(&"ui_confirm")
	leave()


## Waits, unless the player moves on.
func _wait(seconds: float) -> void:
	var timer := get_tree().create_timer(seconds)
	timer.timeout.connect(_step_if.bind(timer))
	_timer = timer
	await stepped
	_timer = null


func _step_if(timer: SceneTreeTimer) -> void:
	if timer == _timer and is_inside_tree():
		stepped.emit()


func _city(id: StringName) -> void:
	phase = String(id)
	var accent := WorldData.accent(id)
	art.accent = accent
	await art.cover(Db.location(id).name)
	if _leaving:
		return
	await _open_place(id)
	var shot: Array = SHOTS[id]
	_camera.look_at_from_position(shot[0], shot[2])
	_mat.set_shader_parameter("shape", float(CITIES.find(id)))
	_mat.set_shader_parameter("accent", accent)
	_mat.set_shader_parameter("gap", 0.16)
	_mat.set_shader_parameter("join", 0.0)
	_mend.show()
	if _move:
		_move.kill()
	_move = create_tween().set_parallel()
	_move.tween_method(func(k: float) -> void: _camera.look_at_from_position((shot[0] as Vector3).lerp(shot[1], k), shot[2]),
		0.0, 1.0, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move.tween_property(_mat, "shader_parameter/gap", 0.0, 1.5).set_delay(1.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_move.tween_property(_mat, "shader_parameter/join", 1.0, 0.12).set_delay(2.75)
	_move.tween_property(_mat, "shader_parameter/join", 0.75, 1.6).set_delay(2.95)
	_move.tween_callback(Audio.play_sfx.bind(&"ui_confirm")).set_delay(2.75)
	await art.uncover()
	art.say(LINES[id])
	await _wait(6.2)
	art.say("")


func _open_place(id: StringName) -> void:
	if is_instance_valid(_place):
		_place.queue_free()
		await get_tree().process_frame
	_place = (load(Db.location(id).scene) as PackedScene).instantiate()
	_place.postcard = true
	add_child(_place)
	_camera.make_current()
	for i in 3:
		await get_tree().process_frame


func _supper() -> void:
	phase = "supper"
	art.accent = WorldData.accent(&"windrow")
	await art.cover("Supper")
	if _leaving:
		return
	await _open_place(&"windrow")
	_mend.hide()
	_evening()
	_lay_table()
	if _move:
		_move.kill()
	var look := TABLE + Vector3(0, 0.72, -0.6)
	_move = create_tween()
	_move.tween_method(func(k: float) -> void: _camera.look_at_from_position(TABLE + Vector3(lerpf(-1.1, 0.4, k), lerpf(2.1, 1.7, k), lerpf(4.3, 3.3, k)), look),
		0.0, 1.0, 40.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in 3:
		await get_tree().process_frame
	await art.uncover()
	var talk := DialogueBox.play(self, "sm_table")
	await talk.finished
	if _leaving:
		return
	art.accent = UiKit.PAPER
	await art.cover("")


## The same town with the sun going down.
func _evening() -> void:
	for n in _place.get_children():
		if n is WorldEnvironment:
			var env: Environment = n.environment
			env.ambient_light_color = Color("8a78b8")
			env.ambient_light_energy = 0.75
			env.fog_light_color = Color("e89a78")
			var sky: ShaderMaterial = env.sky.sky_material
			sky.set_shader_parameter("top", Color("2a2a6a"))
			sky.set_shader_parameter("mid", Color("b8609a"))
			sky.set_shader_parameter("horizon", Color("ffb870"))
			sky.set_shader_parameter("cloud_color", Color("ffb0a0"))
			sky.set_shader_parameter("stars", 0.5)
		elif n is DirectionalLight3D:
			n.light_color = Color("ffb27a")
			n.light_energy = 0.75


func _lay_table() -> void:
	var set_ := Node3D.new()
	set_.position = TABLE
	_place.add_child(set_)
	var kit := WorldKit.new(set_, 7)
	kit.box("toon", Vector3(0, 0, 0), Vector3(3.5, 0.84, 1.15), Color("f4ead2"))
	kit.box("toon", Vector3(0, 0.1, 0.0), Vector3(3.53, 0.1, 1.18), Color("5fbf3a"))
	kit.box("toon", Vector3(0, 0.84, 0), Vector3(3.7, 0.06, 1.3), Color("fffaf0"))
	kit.box("toon", Vector3(0, 0.9, 0), Vector3(3.5, 0.012, 0.42), Color("d8583e"))
	# Bowls, and a stew pot with a ladle.
	for x: float in [-1.3, -0.43, 0.43, 1.3]:
		_bowl(kit, Vector3(x, 0.9, -0.36))
	for p: Vector3 in [Vector3(-1.62, 0.9, 0.05), Vector3(1.62, 0.9, 0.05), Vector3(0.75, 0.9, 0.42)]:
		_bowl(kit, p)
	kit.cyl("toon", Vector3(-0.87, 0.9, 0.2), 0.17, 0.2, 0.2, Color("4a4a58"), 12)
	kit.cyl("toon", Vector3(-0.87, 1.08, 0.2), 0.17, 0.17, 0.03, Color("e8863a"), 12)
	kit.beam("toon", Vector3(-0.83, 1.05, 0.2), Vector3(-0.68, 1.28, 0.25), 0.035, Color("c8c8d4"))
	# A plate of spare sandwiches, a loaf, apples.
	kit.cyl("toon", Vector3(0.0, 0.9, 0.12), 0.3, 0.34, 0.03, Color("dfe8f4"), 12)
	for i in 6:
		kit.box("toon", Vector3(-0.13 + (i % 3) * 0.13, 0.93 + floorf(i / 3.0) * 0.09, 0.12), Vector3(0.11, 0.08, 0.2), Color("e8c07a") if i % 2 == 0 else Color("f6dca0"), 0.12 * i)
	for i in 5:
		kit.ball("toon", Vector3(1.05 + 0.16 * (i % 3), 0.98 + (0.12 if i > 2 else 0.0), 0.15 + 0.06 * (i % 2)), 0.085, [Color("e04a3a"), Color("f0a83a"), Color("8ac04a")][i % 3], 0.95, 5, 8)
	for x: float in [-0.42, 0.62]:
		kit.cyl("toon", Vector3(x, 0.9, 0.2), 0.05, 0.05, 0.18, Color("fffaf0"), 8)
		kit.ball("glow", Vector3(x, 1.13, 0.2), 0.035, Color("ffd88a"), 1.8, 4, 6)
	# The seventh chair, left empty on the near side.
	var wood := Color("8a5a38")
	kit.box("toon", Vector3(0.75, 0.44, 1.05), Vector3(0.5, 0.06, 0.5), wood)
	for s: float in [-0.21, 0.21]:
		kit.beam("toon", Vector3(0.75 + s, 0, 0.84), Vector3(0.75 + s, 0.46, 0.84), 0.05, wood)
		kit.beam("toon", Vector3(0.75 + s, 0, 1.27), Vector3(0.75 + s, 1.0, 1.3), 0.05, wood)
	for y: float in [0.66, 0.86]:
		kit.beam("toon", Vector3(0.54, y, 1.29), Vector3(0.96, y, 1.29), 0.06, wood)
	# Lanterns between the trees.
	for run: Array in [[Vector3(-5.5, 3.5, -2.8), Vector3(0, 3.2, -2.2)], [Vector3(0, 3.2, -2.2), Vector3(5.5, 3.5, -2.8)]]:
		kit.cable(run[0], run[1], 0.5, Color("2a2230"), 0.03)
		for i in range(1, 7):
			var k := i / 7.0
			var p: Vector3 = (run[0] as Vector3).lerp(run[1], k) + Vector3.DOWN * (0.5 * 4.0 * k * (1.0 - k) + 0.16)
			kit.ball("glow", p, 0.11, Color("ffd070") if i % 2 == 0 else Color("ff9a6a"), 1.1, 5, 8)
	kit.beam("toon", Vector3(0, 0, -2.2), Vector3(0, 3.3, -2.2), 0.09, wood)
	kit.light(Vector3(0, 2.4, 0.6), Color("ffc27a"), 1.6, 7.0)
	kit.commit()
	for id: String in SEATS:
		var at: Array = SEATS[id]
		var f := WorldFigure.make(id)
		f.visual.set_weapon("none")
		set_.add_child(f)
		# The cloth hides the legs, so standing lower reads as sitting.
		f.position = Vector3(at[0], -0.2 if at[1] < -0.5 and id != "elin" else 0.0, at[1])
		f.rotation.y = at[2]


func _bowl(kit: WorldKit, at: Vector3) -> void:
	kit.cyl("toon", at, 0.07, 0.14, 0.08, Color("5a8ad0"), 10)
	kit.cyl("toon", at + Vector3.UP * 0.07, 0.11, 0.11, 0.012, Color("e8863a"), 10)
