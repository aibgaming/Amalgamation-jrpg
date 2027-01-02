extends DungeonBase
## Windrow dungeon: a barn that keeps going, full of grain and things that learned to eat it.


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
	wall_color = Color("9c6a50")
	trim_color = Color("f2d27a")
	light_a = Color("ffb84a")
	light_b = Color("9ad768")


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("1a1020"), "mid": Color("4a2430"), "horizon": Color("c8743a"), "stars": 0.6, "disc_size": 0.0, "cloud_amount": 0.2, "cloud_color": Color("7a3a3a")},
		"ambient": Color("d0a088"), "ambient_energy": 0.85, "sun": Color("ffcf8a"), "sun_energy": 1.0, "sun_dir": Vector3(-0.4, 1.0, 0.35),
		"fog": Color("5a2c28"), "fog_begin": 20.0, "fog_end": 85.0, "fog_amount": 0.9, "glow": 0.4, "saturation": 0.95,
	}


func _build() -> void:
	kit.add_material("ground", "ground", {"color_a": Color("a87a44"), "color_b": Color("c0924e"), "tile": 1.0, "line": 0.06, "patch_scale": 0.12})
	super()


func _prop(at: Vector3) -> void:
	for i in 3:
		kit.box("toon", at + Vector3(-1.1 + i * 1.1, 0, 0.5 * (i % 2)), Vector3(1.0, 0.9, 1.5), Color("e0b84e"), 0.1 * i, true)
	kit.box("toon", at + Vector3(0, 0.9, 0.2), Vector3(1.5, 0.9, 1.0), Color("ecc862"), 0.3, true)
	kit.box("toon", at + Vector3(0, 1.1, 0.2), Vector3(1.54, 0.08, 1.04), Color("8a5a34"), 0.3)


func _wall_decor(at: Vector3, n: Vector3, i: int) -> void:
	var side := Vector3.UP.cross(n)
	var yaw := atan2(n.x, n.z)
	for j in 6:
		kit.box("toon", at + side * (j - 2.5) + n * 0.03, Vector3(0.06, WALL_H - 0.5, 0.06), wall_color.darkened(0.35), yaw)
	match i % 4:
		0:
			kit.beam("toon", at - side * 2.6 + n * 0.15 + Vector3.UP * 0.6, at + side * 2.6 + n * 0.15 + Vector3.UP * 6.2, 0.35, Color("5a3020"))
			kit.beam("toon", at + side * 2.6 + n * 0.15 + Vector3.UP * 0.6, at - side * 2.6 + n * 0.15 + Vector3.UP * 6.2, 0.35, Color("5a3020"))
		1:
			kit.cyl("toon", at + n * 1.1, 0.75, 0.6, 1.1, Color("d8b878"), 9, true)
			kit.cyl("toon", at + n * 1.0 + side * 1.4, 0.65, 0.5, 0.95, Color("c8a468"), 9, true)
			kit.cyl("toon", at + n * 1.1 + Vector3.UP * 1.1, 0.5, 0.0, 0.3, Color("ecc862"), 9)
		2:
			kit.beam("toon", at + n * 0.1 + Vector3.UP * 4.2, at + n * 0.9 + Vector3.UP * 4.2, 0.1, Color("3a2018"))
			kit.ball("glow", at + n * 0.9 + Vector3.UP * 3.8, 0.24, light_a, 1.3)
		3:
			for j in 4:
				kit.beam("toon", at + side * (j * 0.7 - 1.0) + n * 0.2 + Vector3.UP * 1.0, at + side * (j * 0.7 - 0.9) + n * 0.2 + Vector3.UP * 3.4, 0.08, Color("a87a54"))
				kit.box("toon", at + side * (j * 0.7 - 0.9) + n * 0.2 + Vector3.UP * 3.4, Vector3(0.45, 0.12, 0.1), Color("8a929a"), yaw)


func _arena(c: Vector3) -> void:
	var r := kit.rng
	var xf: Array[Transform3D] = []
	for i in 1100:
		var a := r.randf() * TAU
		var d := r.randf_range(10.0, 15.0)
		var p := c + Vector3(cos(a) * d, 0, sin(a) * d * 0.95)
		if absf(p.x - c.x) > 14.5 or absf(p.z - c.z - 0.0) > 14.5 or (p.z > c.z + 5 and absf(p.x - c.x) < 4):
			continue
		if p.z > c.z + 8.5:
			continue
		xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.8, 2.8)), p))
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/foliage.gdshader")
	m.set_shader_parameter("root_color", Color("9a6a2a"))
	m.set_shader_parameter("tip_color", Color("ffd86a"))
	m.set_shader_parameter("sway", 0.2)
	kit.scatter(WorldKit.blade_mesh(0.06, 0.8), m, xf)
	# the great doors at the back, a house number nailed on
	var b := c + Vector3(0, 0, -14.4)
	kit.box("toon", b, Vector3(10, 7.5, 0.5), Color("5a3020"))
	kit.box("toon", b + Vector3(0, 0, 0.1), Vector3(8.6, 6.8, 0.5), Color("a8503a"))
	kit.box("toon", b + Vector3(0, 0, 0.2), Vector3(0.3, 6.8, 0.5), Color("5a3020"))
	kit.label("No. 9", b + Vector3(0, 5.2, 0.5), 0.05, 1.6, Color("fff2c4"))
	for s: float in [-1.0, 1.0]:
		kit.light(c + Vector3(s * 9, 4, -8), light_a, 3.5, 16.0)
	kit.light(c + Vector3(0, 5, 6), Color("ffe0a0"), 2.5, 16.0)
