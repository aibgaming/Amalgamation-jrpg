extends DungeonBase
## Kilowatt dungeon: breaker rooms, humming coils, and the turbine hall at the end.

var _rotor: Node3D


func _init() -> void:
	place = &"substation_zero"
	plan = [
		"     ooooo      ",
		"     ooooo      ",
		"     ooOoo      ",
		"     ooooo      ",
		"       B        ",
		"      ..R       ",
		"       G        ",
		"  T.. ... .3T   ",
		"  .2.......p.   ",
		"  L..  .  ...   ",
		"       g        ",
		"      ...       ",
		"  .p.  .  .1.   ",
		"  .4.......l.   ",
		"  T..  .  .p.   ",
		"       S        ",
	]
	groups = {"1": ["stray", "flicker"], "2": ["warden", "stray"], "3": ["mauler"], "4": ["hound", "hound"]}
	loot = [[&"ether", 2], [&"signal_saber", 1], [&"potion", 4]]
	bosses = {"B": {"id": &"night_shift", "flag": "kilowatt_clear", "pre": "kw_boss_pre", "post": "kw_boss_post"}}
	clear_flag = "kilowatt_clear"
	next_chapter = 2
	wall_color = Color("7c7a9c")
	shade_color = Color("24223c")
	beam_color = Color("35334f")
	trim_color = Color("ffd400")


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("05040f"), "mid": Color("120a2c"), "horizon": Color("2a1250"), "stars": 0.0, "disc_size": 0.0, "cloud_amount": 0.0},
		"ambient": Color("b4b0d0"), "ambient_energy": 1.0, "sun": Color("e0e4ff"), "sun_energy": 1.0, "sun_dir": Vector3(0.3, 1.0, 0.25),
		"fog": Color("3a3466"), "fog_begin": 12.0, "fog_end": 60.0, "fog_amount": 0.9, "glow": 0.6, "glow_threshold": 0.9, "saturation": 1.0,
	}


func _build() -> void:
	kit.add_material("ground", "ground", {"color_a": Color("5c5a76"), "color_b": Color("686684"), "tile": 1.5, "line": 0.04, "wet": 0.25, "puddle_a": Color("ffd400"), "puddle_b": Color("19e0ff")})
	super()
	motes(70, Color("8fe8f0"), Vector2(0.035, 0.035), Vector3(0.2, 0.3, 0), 6.0)


func _prop(at: Vector3) -> void:
	kit.box("toon", at, Vector3(2, 1.4, 2), Color("4a4868"), 0, true)
	# The coil is solid too, so the camera goes round it.
	kit.collider(at + Vector3.UP * 3.2, Vector3(1.7, 3.6, 1.7))
	for i in 6:
		kit.cyl("toon", at + Vector3(0, 1.4 + i * 0.5, 0), 0.8 - i * 0.06, 0.8 - i * 0.06, 0.25, Color("c4bcd8"), 10)
		kit.cyl("toon", at + Vector3(0, 1.65 + i * 0.5, 0), 0.4, 0.4, 0.25, Color("1a1430"), 8)
	kit.ball("glow", at + Vector3(0, 4.7, 0), 0.4, light_a)


func _wall_decor(at: Vector3, n: Vector3, i: int) -> void:
	var side := Vector3.UP.cross(n)
	var yaw := atan2(n.x, n.z)
	# conduit along the top of every wall, so the rooms read as one wired building
	for j in 3:
		var y := Vector3.UP * (5.0 + j * 0.42) + n * 0.3
		kit.beam("toon", at - side * 3 + y, at + side * 3 + y, 0.24, [Color("6c5a86"), Color("a88a34"), Color("48708c")][j])
	match i % 5:
		0:
			for j in 3:
				var c := at + side * (j - 1) * 1.5 + n * 0.25
				kit.box("toon", c + Vector3.UP * 0.5, Vector3(1.2, 2.6, 0.5), Color("3b3956"), yaw)
				for q in 4:
					kit.box("sign", c + Vector3.UP * (1.0 + q * 0.5) + n * 0.27, Vector3(0.7, 0.1, 0.03), [light_a, trim_color, light_b][(j + q * 2) % 3], yaw, false, Vector2(kit.rng.randf(), 0))
		1:
			# a fan behind its grille
			var c := at + Vector3.UP * 2.3 + n * 0.12
			kit.box("toon", c - Vector3.UP * 1.3, Vector3(2.8, 2.6, 0.12), Color("3b3956"), yaw)
			for j in 8:
				var a := TAU * j / 8.0
				kit.tri("toon", c + n * 0.1, c + n * 0.1 + (side * cos(a) + Vector3.UP * sin(a)) * 1.1, c + n * 0.1 + (side * cos(a + 0.5) + Vector3.UP * sin(a + 0.5)) * 1.1, Color("9896b4"))
			for j in 5:
				kit.box("toon", c + side * (j - 2) * 0.55 + n * 0.16 - Vector3.UP * 1.3, Vector3(0.08, 2.6, 0.06), Color("24223c"), yaw)
		2:
			# hazard stripes and the words under them
			kit.box("toon", at + Vector3.UP * 1.0 + n * 0.1, Vector3(3.6, 0.7, 0.12), Color("1a1828"), yaw)
			for j in 6:
				var p := at + side * (j * 0.6 - 1.7) + Vector3.UP * 1.02 + n * 0.18
				kit.quad("toon", p, p + side * 0.3, p + side * 0.58 + Vector3.UP * 0.66, p + side * 0.28 + Vector3.UP * 0.66, trim_color)
			kit.label(["DANGER OF LIFE", "BREAKER %02d" % i, "KEEP CLEAR", "NO SHIFT 4"][(i / 5) % 4], at + Vector3.UP * 2.3 + n * 0.14, yaw, 0.55, Color("e8e6f4"))
		3:
			kit.box("toon", at + Vector3.UP * 2.95 + n * 0.1, Vector3(4.8, 0.5, 0.2), Color("24223c"), yaw)
			kit.box("glow", at + Vector3.UP * 3.1 + n * 0.2, Vector3(4.4, 0.16, 0.08), light_a.lerp(Color.WHITE, 0.3), yaw)
			for s: float in [-1.0, 1.0]:
				kit.cyl("toon", at + side * s * 1.6 + n * 0.5, 0.4, 0.4, 1.7, Color("6c6a88"), 8, true)
				kit.cyl("toon", at + side * s * 1.6 + n * 0.5 + Vector3.UP * 1.2, 0.43, 0.43, 0.16, trim_color, 8)
		4:
			# a cable torn off the wall, still live
			var from := at + side * 1.6 + n * 0.3 + Vector3.UP * 4.9
			var end := at + side * 0.3 + n * 0.6 + Vector3.UP * 2.1
			kit.cable(from, end, 0.6, Color("15131f"), 0.1)
			kit.ball("glow", end, 0.09, trim_color)
			kit.box("toon", at - side * 1.3 + Vector3.UP * 0.9 + n * 0.1, Vector3(1.4, 2.0, 0.3), Color("4a4868"), yaw)
			kit.box("glow", at - side * 1.3 + Vector3.UP * 2.3 + n * 0.27, Vector3(0.9, 0.3, 0.04), light_b, yaw)
			spray(end, Vector3.DOWN + n * 0.5, 14, Color("ffe880"), Vector2(0.025, 0.16), 3.5, 0.9, 0.85).speed_scale = 0.7 + 0.1 * (i % 4)


func _arena(c: Vector3) -> void:
	for i in 32:
		var a := TAU * i / 32.0
		var b := TAU * (i + 1) / 32.0
		kit.beam("glow", c + Vector3(cos(a), 0, sin(a)) * 8.5 + Vector3.UP * 0.05, c + Vector3(cos(b), 0, sin(b)) * 8.5 + Vector3.UP * 0.05, 0.14, trim_color)
	for x: float in [-13.0, 13.0]:
		for z: float in [-7.0, 0.0, 6.0]:
			_prop(c + Vector3(x, 0, z))
	for z: float in [-10.0, -3.0, 4.0]:
		truss(c + Vector3(-15, 12.4, z), c + Vector3(15, 12.4, z))
	pool(c, 7.6, Color("c8d4ff"))
	for s: float in [-1.0, 1.0]:
		pool(c + Vector3(s * 10.5, 0, 3), 4.0, light_a.lightened(0.4))
	_turbine(c + Vector3(0, 6.3, -14.9))
	# the time clock everyone punched in on
	for s: float in [-1.0, 1.0]:
		var b2 := c + Vector3(s * 10.6, 0, -14.3)
		kit.box("toon", b2 + Vector3.UP * 5.2, Vector3(6.2, 3.4, 0.5), Color("1a1828"))
		kit.box("toon", b2 + Vector3.UP * 5.0, Vector3(6.6, 0.25, 0.6), trim_color)
	kit.label("SHIFT 3\n02:17", c + Vector3(-10.6, 6.9, -13.98), 0, 1.3, light_b, 1.4)
	kit.label("TIME WORKED\n22 YEARS", c + Vector3(10.6, 6.9, -13.98), 0, 0.95, Color("fff0b0"))
	kit.light(c + Vector3(0, 6, -9), light_a, 3.0, 16.0)
	kit.light(c + Vector3(-9, 5, 4), Color("b8b0ff"), 2.0, 15.0)
	kit.light(c + Vector3(9, 5, 4), trim_color, 1.6, 15.0)


## The turbine that never stopped: dark blades in front of a lit disc, 12 m across.
func _turbine(at: Vector3) -> void:
	var flat := Vector3(PI / 2, 0, 0)
	var k := part(at, flat)
	k.cyl("glow", Vector3(0, 0.1, 0), 5.0, 5.0, 0.05, Color("2a7f9c"), 36)
	k.cyl("glow", Vector3(0, 0.2, 0), 3.4, 3.4, 0.05, Color("58bcd0"), 36)
	for i in 36:
		var a0 := TAU * i / 36.0
		var a1 := TAU * (i + 1) / 36.0
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var up := Vector3.UP * 2.6
		k.quad("toon", d0 * 6.1, d1 * 6.1, d1 * 6.1 + up, d0 * 6.1 + up, Color("6c6a8c"))
		k.quad("toon", d1 * 5.2, d0 * 5.2, d0 * 5.2 + up, d1 * 5.2 + up, Color("3b3956"))
		k.quad("toon", d0 * 5.2 + up, d0 * 6.1 + up, d1 * 6.1 + up, d1 * 5.2 + up, Color("8a88a8") if i % 3 else trim_color)
	k.commit()
	var r := part(at + Vector3(0, 0, 1.1), flat)
	for i in 9:
		var a := TAU * i / 9.0
		var d := Vector3(sin(a), 0, cos(a))
		var t := Vector3(d.z, 0, -d.x)
		var p := [d * 0.9 - t * 0.3, d * 0.9 + t * 0.3 + Vector3.UP * 0.5, d * 4.9 + t * 1.1 + Vector3.UP * 0.7, d * 4.9 - t * 0.5]
		r.quad("toon", p[0], p[1], p[2], p[3], Color("2c2a44"))
		r.quad("toon", p[3], p[2], p[1], p[0], Color("2c2a44"))
	r.lathe("toon", Vector3.ZERO, [Vector2(1.3, 0), Vector2(1.3, 0.7), Vector2(0.8, 1.3), Vector2(0.0, 1.6)], trim_color, 14)
	r.commit()
	_rotor = r.root
	# legs, and the steps up to the walkway in front
	for s: float in [-1.0, 1.0]:
		kit.box("toon", at + Vector3(s * 4.3, -6.3, 1.3), Vector3(1.6, 3.4, 2.4), Color("4a4868"), 0, true)
	kit.box("toon", at + Vector3(0, -6.3, 1.3), Vector3(7.2, 0.9, 2.2), Color("3b3956"), 0, true)
	spray(at + Vector3(4.2, -2.6, 2.4), Vector3(-0.3, 1, 0.5), 24, Color("ffe880"), Vector2(0.03, 0.2), 5.0, 1.2, 0.7)


func _animate(delta: float) -> void:
	if _rotor:
		_rotor.rotate_object_local(Vector3.UP, delta * 1.5)
