extends DungeonBase
## Windrow dungeon: a barn that keeps going, full of grain and things that learned to eat it.

var _wheel: Node3D


func _init() -> void:
	place = &"hollow_granary"
	plan = [
		"  ooooo         ",
		"  ooooo  T.p    ",
		"  ooOoo  .3.    ",
		"  ooooo  L..    ",
		"    B     .     ",
		"    R     .     ",
		"   ...G...2.    ",
		"   p..   ...p   ",
		"          .     ",
		"  T.1.    .     ",
		"  l...g......   ",
		"  p.4.    .3.   ",
		"   .      p.T   ",
		"  ......        ",
		"  p.2. .        ",
		"       S        ",
	]
	groups = {"1": ["windrow_stray", "windrow_pike"], "2": ["windrow_hound", "windrow_hound", "windrow_stray"], "3": ["windrow_warden", "windrow_flicker"], "4": ["windrow_mauler"]}
	loot = [[&"windmill_spear", 1], [&"ether", 3], [&"party_potion", 1]]
	bosses = {"B": {"id": &"tenant", "flag": "windrow_clear", "pre": "wr_boss_pre", "post": "wr_boss_post"}}
	clear_flag = "windrow_clear"
	next_chapter = 3
	wall_color = Color("9a7a68")
	shade_color = Color("3a2526")
	beam_color = Color("4e3430")
	trim_color = Color("f2d27a")
	light_a = Color("ffb84a")
	light_b = Color("8fd8c8")


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("1a1020"), "mid": Color("4a2430"), "horizon": Color("c8743a"), "stars": 0.6, "disc_size": 0.0, "cloud_amount": 0.2, "cloud_color": Color("7a3a3a")},
		"ambient": Color("d0b8b0"), "ambient_energy": 0.85, "sun": Color("ffe0b0"), "sun_energy": 1.0, "sun_dir": Vector3(-0.4, 1.0, 0.35),
		"fog": Color("7a4a3c"), "fog_begin": 12.0, "fog_end": 62.0, "fog_amount": 0.9, "glow": 0.4, "saturation": 0.95,
	}


func _build() -> void:
	kit.add_material("ground", "ground", {"color_a": Color("826c58"), "color_b": Color("927a5a"), "tile": 1.5, "line": 0.03, "patch_scale": 0.12})
	super()
	motes(110, Color("ffe09a"), Vector2(0.07, 0.025), Vector3(0.5, -0.25, 0.2), 7.0)


func _materials() -> void:
	super()
	# planks instead of panels
	kit.materials["hall"].set_shader_parameter("panel", Vector2(0.75, 9.0))
	kit.materials["ceiling"].set_shader_parameter("panel", Vector2(0.75, 9.0))


func _prop(at: Vector3) -> void:
	for i in 3:
		kit.box("toon", at + Vector3(-1.1 + i * 1.1, 0, 0.5 * (i % 2)), Vector3(1.0, 0.9, 1.5), Color("e0b84e"), 0.1 * i, true)
	kit.box("toon", at + Vector3(0, 0.9, 0.2), Vector3(1.5, 0.9, 1.0), Color("ecc862"), 0.3, true)
	kit.box("toon", at + Vector3(0, 1.1, 0.2), Vector3(1.54, 0.08, 1.04), Color("8a5a34"), 0.3)


func _wall_decor(at: Vector3, n: Vector3, i: int) -> void:
	var side := Vector3.UP.cross(n)
	var yaw := atan2(n.x, n.z)
	match i % 6:
		0:
			for s: float in [-1.0, 1.0]:
				kit.beam("toon", at - side * s * 2.6 + n * 0.12 + Vector3.UP * 0.6, at + side * s * 2.6 + n * 0.12 + Vector3.UP * 3.9, 0.3, Color("7a5040"))
		1:
			for j in 3:
				kit.cyl("toon", at + n * (1.0 + 0.1 * j) + side * (j * 1.35 - 1.3), 0.7 - j * 0.06, 0.52, 1.1 - j * 0.15, [Color("c8b088"), Color("b89a70"), Color("d4c098")][j], 9, true)
				kit.cyl("toon", at + n * (1.0 + 0.1 * j) + side * (j * 1.35 - 1.3) + Vector3.UP * (1.1 - j * 0.15), 0.3, 0.42, 0.25, Color("8a6a4c"), 8)
			kit.label("LOT %d: NOT YET EATEN" % (i * 7), at + Vector3.UP * 2.6 + n * 0.12, yaw, 0.42, Color("fff0cc"))
		2:
			_window(at, n, side, yaw)
		3:
			kit.box("toon", at + Vector3.UP * 3.2 + n * 0.12, Vector3(3.4, 0.18, 0.16), Color("7a5040"), yaw)
			for j in 4:
				var p := at + side * (j * 0.8 - 1.2) + n * 0.24
				kit.beam("toon", p + Vector3.UP * 0.9, p + side * 0.08 + Vector3.UP * 3.3, 0.08, Color("b08a68"))
				if j % 2:
					kit.box("toon", p + Vector3.UP * 0.7, Vector3(0.6, 0.5, 0.06), Color("8a929a"), yaw)
				else:
					for q in 3:
						kit.box("toon", p + side * (q - 1) * 0.16 + Vector3.UP * 0.45, Vector3(0.05, 0.6, 0.05), Color("aab2b8"), yaw)
		4:
			# grain pressing out through split boards
			var heap := at + n * 0.7
			kit.cyl("toon", heap, 1.45, 0.4, 0.9, Color("d8ac4c"), 11)
			kit.cyl("toon", heap + Vector3.UP * 0.9, 0.4, 0.0, 0.35, Color("ecc868"), 11)
			kit.box("toon", at + n * 0.06 + Vector3.UP * 0.8, Vector3(0.9, 2.4, 0.12), Color("e0b858"), yaw)
			for s: float in [-1.0, 1.0]:
				kit.beam("toon", at + side * s * 0.5 + n * 0.14 + Vector3.UP * 0.5, at + side * s * 0.9 + n * 0.3 + Vector3.UP * 3.4, 0.26, Color("7a5040"))
			spray(at + n * 0.3 + Vector3.UP * 2.9, n + Vector3.DOWN, 26, Color("ffd878"), Vector2(0.05, 0.1), 0.9, 0.75)
		5:
			# pulley and sack hoist
			kit.beam("toon", at + Vector3.UP * 5.6, at + n * 1.9 + Vector3.UP * 5.6, 0.26, Color("7a5040"))
			kit.beam("toon", at + n * 1.7 + Vector3.UP * 3.6, at + n * 1.7 + Vector3.UP * 5.6, 0.06, Color("d8c8a8"))
			kit.cyl("toon", at + n * 1.7 + Vector3.UP * 2.7, 0.5, 0.3, 0.9, Color("c8b088"), 9)
			kit.label("No. %d" % (1 + i % 8), at + Vector3.UP * 1.5 + n * 0.12, yaw, 1.1, Color("fff0cc"))


## Evening through a loft window: the cool second light in all the brown.
func _window(at: Vector3, n: Vector3, side: Vector3, yaw: float) -> void:
	var w := at + Vector3.UP * 1.4
	kit.box("toon", w - Vector3.UP * 0.15 + n * 0.05, Vector3(2.9, 2.5, 0.14), Color("5a3a34"), yaw)
	kit.box("glow", w + n * 0.1, Vector3(2.5, 2.2, 0.1), light_b.darkened(0.25), yaw)
	kit.box("glow", w + n * 0.11, Vector3(2.5, 0.8, 0.1), Color("f0c890").darkened(0.15), yaw)
	for s: float in [-0.42, 0.42]:
		kit.box("toon", w + side * s + n * 0.18, Vector3(0.1, 2.2, 0.08), Color("5a3a34"), yaw)
	kit.box("toon", w + Vector3.UP * 1.2 + n * 0.18, Vector3(2.5, 0.1, 0.08), Color("5a3a34"), yaw)
	pool(at + n * 2.0, 1.9, light_b)


func _arena(c: Vector3) -> void:
	var r := kit.rng
	var xf: Array[Transform3D] = []
	for i in 900:
		var x := r.randf_range(10.5, 14.5) * (1.0 if i % 2 else -1.0)
		var p := c + Vector3(x, 0, r.randf_range(-10.0, 8.0))
		xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.6, 2.6)), p))
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/foliage.gdshader")
	m.set_shader_parameter("root_color", Color("8a683a"))
	m.set_shader_parameter("tip_color", Color("f0cc70"))
	m.set_shader_parameter("sway", 0.2)
	kit.scatter(WorldKit.blade_mesh(0.06, 0.8), m, xf)
	for z: float in [-10.0, -3.0, 4.0]:
		truss(c + Vector3(-15, 12.4, z), c + Vector3(15, 12.4, z))
	pool(c, 7.6, Color("ffe2b0"))
	_silo(c + Vector3(0, 0, -12.2))
	for s: float in [-1.0, 1.0]:
		_small_silo(c + Vector3(s * 9.6, 0, -13.0))
		kit.light(c + Vector3(s * 9, 5, -7), light_a, 2.6, 15.0)
	kit.light(c + Vector3(0, 6, 5), light_b, 1.6, 15.0)


## The house number is nailed to the silo it lives in.
func _silo(at: Vector3) -> void:
	var tin := Color("b0a8a0")
	kit.lathe("toon", at, [Vector2(0.9, 2.6), Vector2(3.9, 5.0), Vector2(3.9, 11.0), Vector2(2.2, 12.8), Vector2(0.0, 13.2)], tin, 20)
	for i in 4:
		kit.cyl("toon", at + Vector3.UP * (5.0 + i * 1.9), 4.0, 4.0, 0.28, Color("a8503a") if i % 3 == 0 else Color("7c7470"), 20)
	for i in 10:
		var d := Vector3(sin(TAU * i / 10.0), 0, cos(TAU * i / 10.0))
		kit.beam("toon", at + d * 3.95 + Vector3.UP * 5.0, at + d * 3.95 + Vector3.UP * 11.0, 0.14, Color("8c8480"))
	for d: Vector3 in [Vector3(-3, 0, -2), Vector3(3, 0, -2), Vector3(-3, 0, 2), Vector3(3, 0, 2)]:
		kit.box("toon", at + d, Vector3(0.5, 5.4, 0.5), beam_color, 0, true)
	for s: float in [-1.0, 1.0]:
		kit.beam("toon", at + Vector3(s * 3, 0.4, 2), at + Vector3(-s * 3, 4.6, 2), 0.24, Color("7a5040"))
	kit.box("toon", at + Vector3(0, 7.0, 3.9), Vector3(3.6, 2.2, 0.3), Color("a8402e"))
	kit.label("No. 9", at + Vector3(0, 8.1, 4.1), 0, 1.7, Color("fff2c4"))
	# grain still falling, and the heap it has made
	kit.cyl("toon", at, 3.4, 1.2, 1.1, Color("d8ac4c"), 16)
	kit.cyl("toon", at + Vector3.UP * 1.1, 1.2, 0.0, 0.7, Color("ecc868"), 16)
	kit.collider(at + Vector3.UP, Vector3(5, 2, 4.6))
	kit.cyl("glow", at + Vector3.UP * 1.5, 0.22, 0.3, 1.2, Color("d8a848"), 8)
	spray(at + Vector3.UP * 2.7, Vector3.DOWN, 60, Color("ffdc80"), Vector2(0.06, 0.14), 1.6, 0.6)
	# the hoist wheel on its face, still turning
	var k := part(at + Vector3(0, 11.6, 3.4), Vector3(PI / 2, 0, 0))
	for i in 12:
		var a0 := TAU * i / 12.0
		var a1 := TAU * (i + 1) / 12.0
		var d0 := Vector3(sin(a0), 0, cos(a0)) * 1.3
		k.beam("toon", d0, Vector3(sin(a1), 0, cos(a1)) * 1.3, 0.24, Color("5a3a34"))
		if i % 2 == 0:
			k.beam("toon", Vector3.ZERO, d0, 0.14, trim_color)
	k.commit()
	_wheel = k.root


func _small_silo(at: Vector3) -> void:
	kit.lathe("toon", at, [Vector2(0.5, 1.2), Vector2(1.9, 2.4), Vector2(1.9, 7.4), Vector2(0.0, 9.0)], Color("c89a58"), 14)
	for i in 3:
		kit.cyl("toon", at + Vector3.UP * (2.4 + i * 2.3), 1.97, 1.97, 0.22, Color("7a5040"), 14)
	for d: Vector3 in [Vector3(-1.4, 0, 1), Vector3(1.4, 0, 1), Vector3(0, 0, -1.6)]:
		kit.box("toon", at + d, Vector3(0.3, 2.6, 0.3), beam_color)
	kit.collider(at + Vector3.UP * 2, Vector3(3.4, 4, 3))


func _animate(delta: float) -> void:
	if _wheel:
		_wheel.rotate_object_local(Vector3.UP, -delta * 0.6)
