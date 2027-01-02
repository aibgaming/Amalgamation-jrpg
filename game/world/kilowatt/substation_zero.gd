extends DungeonBase
## Kilowatt dungeon: breaker rooms, humming coils, and the turbine hall at the end.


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
	wall_color = Color("5c5288")
	trim_color = Color("ffd400")


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("05040f"), "mid": Color("120a2c"), "horizon": Color("2a1250"), "stars": 0.0, "disc_size": 0.0, "cloud_amount": 0.0},
		"ambient": Color("8a7ae0"), "ambient_energy": 1.25, "sun": Color("a0a8ff"), "sun_energy": 1.1, "sun_dir": Vector3(0.3, 1.0, 0.25),
		"fog": Color("1c0f3c"), "fog_begin": 18.0, "fog_end": 75.0, "fog_amount": 0.95, "glow": 0.9, "glow_threshold": 0.85,
	}


func _build() -> void:
	kit.add_material("ground", "ground", {"color_a": Color("3a3456"), "color_b": Color("463e68"), "tile": 1.5, "line": 0.05, "wet": 0.35, "puddle_a": Color("ffd400"), "puddle_b": Color("19e0ff")})
	super()


func _prop(at: Vector3) -> void:
	kit.box("toon", at, Vector3(2, 1.4, 2), Color("463c70"), 0, true)
	# The coil is solid too, so the camera goes round it.
	kit.collider(at + Vector3.UP * 3.2, Vector3(1.7, 3.6, 1.7))
	for i in 6:
		kit.cyl("toon", at + Vector3(0, 1.4 + i * 0.5, 0), 0.8 - i * 0.06, 0.8 - i * 0.06, 0.25, Color("c9b6e8"), 10)
		kit.cyl("toon", at + Vector3(0, 1.65 + i * 0.5, 0), 0.4, 0.4, 0.25, Color("1a1430"), 8)
	kit.ball("glow", at + Vector3(0, 4.7, 0), 0.4, light_a)


func _wall_decor(at: Vector3, n: Vector3, i: int) -> void:
	var side := Vector3.UP.cross(n)
	var yaw := atan2(n.x, n.z)
	match i % 4:
		0:
			for j in 3:
				var c := at + side * (j - 1) * 1.5 + n * 0.25
				kit.box("toon", c + Vector3.UP * 0.5, Vector3(1.2, 2.4, 0.5), Color("2f2750"), yaw)
				for q in 4:
					kit.box("sign", c + Vector3.UP * (0.9 + q * 0.5) + n * 0.27, Vector3(0.7, 0.1, 0.03), [light_a, light_b, trim_color][(j + q) % 3], yaw, false, Vector2(kit.rng.randf(), 0))
		1:
			for j in 3:
				kit.beam("toon", at - side * 3 + n * 0.3 + Vector3.UP * (4.4 + j * 0.5), at + side * 3 + n * 0.3 + Vector3.UP * (4.4 + j * 0.5), 0.26, [Color("8a5aa8"), Color("c8a030"), Color("4a78a8")][j])
		2:
			kit.box("toon", at + Vector3.UP * 2.0 + n * 0.1, Vector3(2.6, 1.8, 0.15), Color("1a1430"), yaw)
			for j in 5:
				kit.box("toon", at + side * (j * 0.5 - 1.0) + Vector3.UP * 2.1 + n * 0.2, Vector3(0.3, 1.6, 0.08), trim_color if j % 2 == 0 else Color("1a1430"), yaw)
		3:
			kit.box("glow", at + Vector3.UP * 3.4 + n * 0.08, Vector3(4.5, 0.12, 0.08), light_a, yaw)


func _arena(c: Vector3) -> void:
	for i in 32:
		var a := TAU * i / 32.0
		var b := TAU * (i + 1) / 32.0
		kit.beam("glow", c + Vector3(cos(a), 0, sin(a)) * 8.5 + Vector3.UP * 0.05, c + Vector3(cos(b), 0, sin(b)) * 8.5 + Vector3.UP * 0.05, 0.14, light_b)
	for x: float in [-13.0, 13.0]:
		for z: float in [-10.0, 0.0, 6.0]:
			_prop(c + Vector3(x, 0, z))
	# the time clock everyone punched in on
	var b2 := c + Vector3(0, 0, -14.2)
	kit.cyl("toon", b2 + Vector3(0, 0, -0.3), 4.5, 4.5, 0.5, Color("2f2750"), 20)
	kit.box("toon", b2, Vector3(9, 7, 0.6), Color("2f2750"))
	kit.label("SHIFT 3\n02:17", b2 + Vector3(0, 4.4, 0.35), 0, 2.2, light_b, 1.5)
	kit.label("TIME WORKED: 22 YEARS", b2 + Vector3(0, 1.8, 0.35), 0, 0.6, Color.WHITE)
	kit.light(c + Vector3(0, 5, -10), light_b, 4.0, 18.0)
	kit.light(c + Vector3(-9, 5, 4), light_a, 3.0, 16.0)
	kit.light(c + Vector3(9, 5, 4), trim_color, 3.0, 16.0)
