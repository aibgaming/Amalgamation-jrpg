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
	wall_color = Color("86707c")
	shade_color = Color("2e2030")
	beam_color = Color("402c3a")
	trim_color = Color("ffb04a")
	light_a = Color("ff7a2a")
	light_b = Color("7a9cff")


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("12081c"), "mid": Color("4a1430"), "horizon": Color("ff5a2a"), "stars": 0.0, "disc_size": 0.0, "cloud_amount": 0.35, "cloud_color": Color("6a2030")},
		"ambient": Color("c4b0bc"), "ambient_energy": 0.9, "sun": Color("ffdcc0"), "sun_energy": 1.0, "sun_dir": Vector3(0.35, 1.0, 0.3),
		"fog": Color("6e3440"), "fog_begin": 12.0, "fog_end": 60.0, "fog_amount": 0.9, "glow": 0.7, "glow_threshold": 0.9, "saturation": 1.0,
	}


func _build() -> void:
	kit.add_material("ground", "ground", {"color_a": Color("66585f"), "color_b": Color("736463"), "tile": 2.0, "line": 0.04})
	kit.add_material("molten", "water", {"deep": Color("d8300a"), "shallow": Color("ff8a1a"), "foam": Color("fff0a0"), "emissive": 1.3, "speed": 0.35, "scale": 0.5, "swell": 0.02})
	super()
	motes(90, Color("ffb050"), Vector2(0.045, 0.045), Vector3(0.15, 0.9, 0), 4.0, 1.5)


func _prop(at: Vector3) -> void:
	# crucible on a stand
	kit.lathe("toon", at, [Vector2(1.5, 0), Vector2(1.2, 0.5), Vector2(0.8, 0.8), Vector2(1.5, 1.7), Vector2(1.7, 2.3), Vector2(1.5, 2.4)], Color("4a3038"), 12)
	kit.cyl("molten", at + Vector3.UP * 2.3, 1.45, 1.45, 0.06, Color.WHITE, 12)
	kit.collider(at + Vector3.UP * 1.2, Vector3(2.8, 2.4, 2.8))
	kit.light(at + Vector3.UP * 3.4, light_a, 3.0, 11.0)


func _wall_decor(at: Vector3, n: Vector3, i: int) -> void:
	var side := Vector3.UP.cross(n)
	var yaw := atan2(n.x, n.z)
	match i % 6:
		0:
			_oven(at, n, side, yaw)
		1, 4:
			# finished panes, leaning where somebody left them
			for j in 4:
				var col := [Color(0.45, 0.55, 1.0, 0.6), Color(1.0, 0.5, 0.65, 0.6), Color(0.5, 0.95, 0.85, 0.6), Color(1.0, 0.85, 0.4, 0.6)][(j + i) % 4] as Color
				var p := at + side * (j * 1.15 - 2.2) + n * 0.8
				var up := Vector3.UP * (2.9 - 0.3 * ((j + i) % 3)) - n * 0.5
				kit.quad("glass", p, p + side, p + side + up, p + up, col)
				kit.beam("toon", p, p + up, 0.08, beam_color)
				kit.beam("toon", p + up, p + side + up, 0.08, beam_color)
				# the cut of light across each pane
				var q := p + n * 0.03
				kit.quad("glass", q + side * 0.2 + up * 0.3, q + side * 0.4 + up * 0.3, q + side * 0.8 + up * 0.85, q + side * 0.6 + up * 0.85, Color(1, 1, 1, 0.45))
		2:
			# a channel of molten glass feeding the ovens
			kit.beam("molten", at - side * 3 + n * 0.45 + Vector3.UP * 5.1, at + side * 3 + n * 0.45 + Vector3.UP * 5.1, 0.36, Color.WHITE)
			kit.beam("toon", at - side * 3 + n * 0.45 + Vector3.UP * 4.8, at + side * 3 + n * 0.45 + Vector3.UP * 4.8, 0.6, Color("584450"))
			for s: float in [-1.5, 1.5]:
				kit.beam("toon", at + side * s + Vector3.UP * 3.9, at + side * s + n * 0.7 + Vector3.UP * 4.6, 0.18, beam_color)
			kit.label(["COOL SLOWLY", "1100 DEGREES", "DO NOT BREATHE IN", "NO MIRRORS"][(i / 6) % 4], at + Vector3.UP * 2.2 + n * 0.12, yaw, 0.6, Color("ffdca8"))
			spray(at + n * 0.5 + Vector3.UP * 4.7, Vector3.DOWN, 5, Color("ffb050"), Vector2(0.06, 0.14), 0.6, 1.0)
		3:
			for row in 2:
				kit.box("toon", at + n * 0.5 + Vector3.UP * (0.7 + row * 1.2), Vector3(4.2, 0.12, 0.9), beam_color, yaw)
				for j in 4:
					var col: Color = [Color("6a82e8"), Color("e87a98"), Color("58c0b0"), Color("f0b858")][(j + row + i) % 4]
					var p := at + n * 0.5 + side * (j * 1.0 - 1.5) + Vector3.UP * (0.82 + row * 1.2)
					kit.lathe("toon", p, [Vector2(0.2, 0), Vector2(0.32, 0.25), Vector2(0.12, 0.55), Vector2(0.18, 0.75)], col, 8)
			kit.collider(at + n * 0.5 + Vector3.UP, Vector3(4.2, 2, 0.9), yaw)
		5:
			for s: float in [-1.0, 1.0]:
				kit.beam("toon", at + side * s * 1.9 + n * 0.4, at + side * s * 1.9 + n * 0.4 + Vector3.UP * 6.8, 0.5, Color("6e5864"))
				for y: float in [1.2, 3.2, 5.4]:
					kit.box("toon", at + side * s * 1.9 + n * 0.4 + Vector3.UP * y, Vector3(0.66, 0.2, 0.66), trim_color.darkened(0.2), yaw)
			kit.box("glow", at + Vector3.UP * 1.3 + n * 0.1, Vector3(2.0, 2.2, 0.06), Color("5670c8"), yaw)
			for s: float in [-0.35, 0.35]:
				kit.box("toon", at + side * s + Vector3.UP * 1.3 + n * 0.16, Vector3(0.1, 2.2, 0.06), beam_color, yaw)


func _oven(at: Vector3, n: Vector3, side: Vector3, yaw: float) -> void:
	kit.box("toon", at + n * 0.5, Vector3(3.4, 3.4, 1.2), Color("6a4a50"), yaw, true)
	kit.box("toon", at + n * 0.5 + Vector3.UP * 3.4, Vector3(3.8, 0.3, 1.5), beam_color, yaw)
	for layer in 3:
		var w := 1.1 - layer * 0.28
		arch(at + n * (1.12 + layer * 0.02) + Vector3.UP * 0.5, side, w, w * 1.1, [Color("d8581c"), Color("ff9a30"), Color("ffe08a")][layer])
	for j in 5:
		kit.box("toon", at + n * 1.25 + side * (j * 0.45 - 0.9) + Vector3.UP * 0.4, Vector3(0.09, 2.3, 0.08), Color("2a1a20"), yaw)
	pool(at + n * 2.9, 2.0, Color("ff9a50"))


func _arena(c: Vector3) -> void:
	# a moat of molten glass either side
	for s: float in [-1.0, 1.0]:
		kit.box("molten", c + Vector3(s * 12.9, 0, -3), Vector3(3.6, 0.12, 20), Color.WHITE)
		kit.box("toon", c + Vector3(s * 10.9, 0, -3), Vector3(0.5, 0.7, 20), Color("584450"), 0, true)
		kit.light(c + Vector3(s * 11, 3, -6), light_a, 3.0, 14.0)
		kit.light(c + Vector3(s * 11, 3, 4), light_a, 2.0, 12.0)
		for j in 2:
			spray(c + Vector3(s * 12.6, 0.2, -8 + j * 9), Vector3.UP, 12, Color("ffc060"), Vector2(0.05, 0.12), 4.5, 1.4, 0.4)
	for z: float in [-9.0, -2.0, 5.0]:
		truss(c + Vector3(-15, 12.4, z), c + Vector3(15, 12.4, z))
	pool(c, 7.6, Color("ffd8b8"))
	_furnace(c + Vector3(0, 0, -14.9))
	# the lenses, hung in a fan either side of the furnace
	for s: float in [-1.0, 1.0]:
		for i in 2:
			var p := c + Vector3(s * (8.2 + i * 4.2), 8.6 - i * 1.6, -13.2)
			for j in 16:
				var t0 := TAU * j / 16.0
				var t1 := TAU * (j + 1) / 16.0
				var d0 := Vector3(cos(t0), sin(t0), 0)
				var d1 := Vector3(cos(t1), sin(t1), 0)
				kit.tri("glass", p, p + d0 * 1.8, p + d1 * 1.8, [Color(0.5, 0.62, 1.0, 0.6), Color(1.0, 0.55, 0.7, 0.6)][i])
				kit.beam("toon", p + d0 * 1.85, p + d1 * 1.85, 0.2, trim_color)
			kit.quad("glass", p + Vector3(-1.2, -0.9, 0.05), p + Vector3(-0.7, -1.2, 0.05), p + Vector3(1.0, 0.9, 0.05), p + Vector3(0.5, 1.2, 0.05), Color(1, 1, 1, 0.5))
			kit.beam("toon", p + Vector3.UP * 1.9, Vector3(p.x, 12.8, p.z), 0.08, beam_color)


## The mother furnace: three arches deep, with a crucible tipped over it that never empties.
func _furnace(at: Vector3) -> void:
	var brick := Color("6a4a50")
	kit.box("toon", at + Vector3(0, 0, 1.0), Vector3(11, 7.4, 2.2), brick, 0, true)
	kit.box("toon", at + Vector3(0, 7.4, 1.0), Vector3(12, 0.7, 2.8), beam_color)
	kit.box("toon", at + Vector3(0, 8.1, 0.7), Vector3(4.4, 5.2, 1.5), brick.darkened(0.15))
	for s: float in [-1.0, 1.0]:
		kit.box("toon", at + Vector3(s * 5.1, 0, 1.3), Vector3(1.4, 7.4, 2.6), brick.lightened(0.12))
		for y: float in [1.2, 3.4, 5.6]:
			kit.box("toon", at + Vector3(s * 5.1, y, 1.3), Vector3(1.6, 0.26, 2.8), trim_color.darkened(0.15))
	var tones := [Color("3a1c20"), Color("c8481a"), Color("ff8a28"), Color("ffc860"), Color("fff0b8")]
	for i in tones.size():
		var w := 3.9 - i * 0.62
		arch(at + Vector3(0, 0.1, 2.14 + i * 0.03), Vector3.RIGHT, w, w * 0.62, tones[i])
	for j in 7:
		kit.box("toon", at + Vector3((j - 3) * 1.05, 0, 2.4), Vector3(0.14, 5.4 - absf(j - 3.0) * 0.55, 0.12), Color("2a1a20"))
	kit.label("MIND THE GLASS", at + Vector3(0, 7.76, 2.45), 0, 0.62, Color("ffdca8"))
	pool(at + Vector3(0, 0, 5.0), 4.6, Color("ff9a50"))
	# crucible on its gantry, tipped
	var k := part(at + Vector3(-4.6, 10.4, 2.6), Vector3(0, 0, -0.75))
	k.lathe("toon", Vector3(0, -1.2, 0), [Vector2(0.7, 0), Vector2(1.3, 0.8), Vector2(1.5, 2.0), Vector2(1.35, 2.1)], Color("584450"), 14)
	k.cyl("toon", Vector3(0, 0.3, 0), 1.52, 1.52, 0.24, trim_color, 14)
	k.cyl("molten", Vector3(0, 0.88, 0), 1.3, 1.3, 0.05, Color.WHITE, 14)
	k.commit()
	kit.beam("toon", at + Vector3(-4.6, 10.6, 2.6), at + Vector3(-4.6, 12.6, 2.6), 0.2, beam_color)
	kit.beam("molten", at + Vector3(-3.0, 10.1, 2.6), at + Vector3(-2.7, 8.0, 2.6), 0.5, Color.WHITE)
	kit.box("molten", at + Vector3(-0.2, 8.05, 2.5), Vector3(6.0, 0.16, 0.7), Color.WHITE)
	spray(at + Vector3(-2.7, 8.4, 2.9), Vector3(0.1, 1, 0.6), 30, Color("ffd070"), Vector2(0.05, 0.14), 4.0, 1.3, 0.1)
