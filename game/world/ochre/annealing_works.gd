extends DungeonBase
## Ochre dungeon: furnaces, channels of molten glass, and lenses stacked like tombstones.


func _init() -> void:
	place = &"annealing_works"
	plan = [
		"       ooooo    ",
		"       ooooo    ",
		"       ooOoo    ",
		"       ooooo    ",
		"         B      ",
		"  T.p   .R.     ",
		"  .3..   G      ",
		"  ..L. .....    ",
		"   .   .2.p.    ",
		"   g   .....    ",
		"   .     .      ",
		" ..4.......     ",
		" .p..   .1.  .T ",
		" T...   ..l..3. ",
		"         .   p. ",
		"         S      ",
	]
	groups = {"1": ["ochre_flicker", "ochre_stray", "ochre_stray"], "2": ["ochre_warden", "ochre_warden"], "3": ["ochre_mauler", "ochre_flicker"], "4": ["ochre_pike", "ochre_hound", "ochre_pike"]}
	loot = [[&"hi_potion", 3], [&"desert_rose", 1], [&"revive", 2]]
	bosses = {"B": {"id": &"mother_crucible", "flag": "ochre_clear", "pre": "oc_boss_pre", "post": "oc_boss_post"}}
	clear_flag = "ochre_clear"
	next_chapter = 4
	wall_color = Color("9a4e38")
	trim_color = Color("ffb04a")
	light_a = Color("ff7a2a")
	light_b = Color("5a6aff")


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("12081c"), "mid": Color("4a1430"), "horizon": Color("ff5a2a"), "stars": 0.0, "disc_size": 0.0, "cloud_amount": 0.35, "cloud_color": Color("6a2030")},
		"ambient": Color("c87a8a"), "ambient_energy": 1.1, "sun": Color("ffa870"), "sun_energy": 1.4, "sun_dir": Vector3(0.35, 1.0, 0.3),
		"fog": Color("6a1c24"), "fog_begin": 18.0, "fog_end": 80.0, "fog_amount": 0.9, "glow": 0.9, "glow_threshold": 0.85,
	}


func _build() -> void:
	kit.add_material("ground", "ground", {"color_a": Color("6a3a40"), "color_b": Color("7c4646"), "tile": 2.0, "line": 0.04})
	kit.add_material("molten", "water", {"deep": Color("d8300a"), "shallow": Color("ff8a1a"), "foam": Color("fff0a0"), "emissive": 1.3, "speed": 0.35, "scale": 0.5, "swell": 0.02})
	super()


func _prop(at: Vector3) -> void:
	# crucible on a stand
	kit.lathe("toon", at, [Vector2(1.5, 0), Vector2(1.2, 0.5), Vector2(0.8, 0.8), Vector2(1.5, 1.7), Vector2(1.7, 2.3), Vector2(1.5, 2.4)], Color("4a3038"), 12)
	kit.cyl("molten", at + Vector3.UP * 2.3, 1.45, 1.45, 0.06, Color.WHITE, 12)
	kit.collider(at + Vector3.UP * 1.2, Vector3(2.8, 2.4, 2.8))
	kit.light(at + Vector3.UP * 3.4, light_a, 3.0, 11.0)


func _wall_decor(at: Vector3, n: Vector3, i: int) -> void:
	var side := Vector3.UP.cross(n)
	var yaw := atan2(n.x, n.z)
	match i % 4:
		0:
			kit.box("toon", at + n * 0.5, Vector3(3.2, 3.4, 1.2), Color("7a3a30"), yaw, true)
			kit.box("glow", at + n * 1.08 + Vector3.UP * 0.6, Vector3(1.7, 1.5, 0.08), Color("ff7a1a"), yaw)
			for j in 4:
				kit.box("toon", at + n * 1.15 + side * (j * 0.45 - 0.68) + Vector3.UP * 0.6, Vector3(0.1, 1.5, 0.08), Color("2a1418"), yaw)
			kit.box("toon", at + n * 0.4 + Vector3.UP * 3.4, Vector3(1.4, 3.6, 0.9), Color("8a4434"), yaw)
		1:
			for j in 4:
				var col := [Color(0.4, 0.5, 1.0, 0.55), Color(1.0, 0.5, 0.7, 0.55), Color(0.5, 1.0, 0.9, 0.55), Color(1.0, 0.9, 0.4, 0.55)][j] as Color
				kit.quad("glass", at + side * (j * 1.1 - 2.1) + n * 0.6, at + side * (j * 1.1 - 1.2) + n * 0.6, at + side * (j * 1.1 - 1.2) + n * 0.2 + Vector3.UP * 2.6, at + side * (j * 1.1 - 2.1) + n * 0.2 + Vector3.UP * 2.6, col)
		2:
			kit.beam("molten", at - side * 3 + n * 0.35 + Vector3.UP * 5.0, at + side * 3 + n * 0.35 + Vector3.UP * 5.0, 0.3, Color.WHITE)
			kit.beam("toon", at - side * 3 + n * 0.35 + Vector3.UP * 4.75, at + side * 3 + n * 0.35 + Vector3.UP * 4.75, 0.5, Color("3a2028"))
		3:
			for j in 3:
				kit.ball("toon", at + n * 0.9 + side * (j * 1.0 - 1.0) + Vector3.UP * 0.4, 0.42, [Color("5a6aff"), Color("ff6a9a"), Color("3ad0c0")][j], 1.0, 5, 8)


func _arena(c: Vector3) -> void:
	# a moat of glass either side, lenses overhead
	for s: float in [-1.0, 1.0]:
		kit.box("molten", c + Vector3(s * 12.6, 0, -3), Vector3(3.6, 0.12, 20), Color.WHITE)
		kit.box("toon", c + Vector3(s * 10.6, 0, -3), Vector3(0.5, 0.7, 20), Color("4a3038"), 0, true)
		kit.light(c + Vector3(s * 11, 3, -6), light_a, 4.0, 15.0)
		kit.light(c + Vector3(s * 11, 3, 4), light_a, 3.0, 13.0)
	for i in 5:
		var a := -0.9 + i * 0.45
		var p := c + Vector3(sin(a) * 12.0, 6.5 + cos(a) * 3.0, -11.5)
		for j in 12:
			var t0 := TAU * j / 12.0
			var t1 := TAU * (j + 1) / 12.0
			kit.tri("glass", p, p + Vector3(cos(t0), sin(t0), 0) * 1.9, p + Vector3(cos(t1), sin(t1), 0) * 1.9, Color(0.55, 0.6, 1.0, 0.4))
			kit.beam("toon", p + Vector3(cos(t0), sin(t0), 0) * 1.95, p + Vector3(cos(t1), sin(t1), 0) * 1.95, 0.2, trim_color)
	kit.box("glow", c + Vector3(0, 0, -14.3), Vector3(7, 5, 0.3), Color("ff6a1a"))
	kit.box("toon", c + Vector3(0, 5, -14.2), Vector3(9, 1.4, 0.9), Color("4a3038"))
	kit.label("MIND THE GLASS", c + Vector3(0, 5.7, -13.7), 0, 0.9, trim_color)
