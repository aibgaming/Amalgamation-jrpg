extends CityBase
## Desert city: sandstone terraces and blown-glass domes, arranged around one enormous lens.

const SAND := Color("eeb46e")
const INDIGO := Color("4b3bd6")
var _lens: Node3D


func _init() -> void:
	place = &"ochre"
	spawn = Vector3(0, 0.1, 54)
	gate_pos = Vector3(0, 0, 62)
	post_pos = Vector3(6.3, 0, 38)
	post_yaw = -PI / 2
	dungeon_pos = Vector3(0, 0, -53)
	dungeon_exit = Vector3(0, 0.1, -45)
	dungeon_flag = "join_samira"
	auto_scenes = [["", "oc_arrive", "oc_arrive"], ["ochre_clear", "oc_after_done", "oc_after"]]


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("2a1a7a"), "mid": Color("d85a6a"), "horizon": Color("ffc05a"), "disc_color": Color("fff0c0"), "disc_dir": Vector3(0.45, 0.22, -1.0), "disc_size": 0.16, "stars": 0.5, "cloud_color": Color("ff9a7a"), "cloud_amount": 0.33},
		"ambient": Color("a888c8"), "ambient_energy": 0.8, "sun": Color("ffcf90"), "sun_energy": 1.35, "sun_dir": Vector3(0.75, 0.6, -0.35),
		"fog": Color("f0986a"), "fog_begin": 50.0, "fog_end": 240.0, "fog_amount": 0.8, "glow": 0.4, "saturation": 1.05,
	}


func _build() -> void:
	ground({"color_a": Color("dca05c"), "color_b": Color("e6ae68"), "tile": 400.0, "line": 0.0, "patch_scale": 0.09})
	kit.add_material("path", "ground", {"color_a": Color("c88450"), "color_b": Color("d69660"), "tile": 1.4, "line": 0.06, "patch_scale": 0.25})
	kit.add_material("water", "water", {"deep": Color("1a6a9a"), "shallow": Color("4ad0d8"), "swell": 0.01, "scale": 0.4})
	path([Vector3(0, 0, 66), Vector3(0, 0, 14), Vector3(0, 0, -14), Vector3(0, 0, -56)], 9)
	path([Vector3(-42, 0, 0), Vector3(42, 0, 0)], 7, "path", 0.025)
	kit.cyl("path", Vector3(0, 0.0, 0), 17, 17, 0.035, Color.WHITE, 32)
	_plaza()
	_streets()
	_works()
	_far()
	bounds(-40, -54, 42, 64)
	drift(160, Vector3(38, 4, 50), Vector3(0, 4, 5), Color("ffe0a8"), 0.05, Vector3(-2.4, 0.1, 0.8), 7.0)
	crowd_kinds = ["robe", "robe", "dress", "worker", "robe", "girl"]
	crowd_looks = [
		{"coat": "f4ead8", "trim": "4b3bd6", "legs": "c8a878", "skin": "8a5638", "hair": "f4ead8"},
		{"coat": "4b3bd6", "trim": "ffd400", "legs": "2a2060", "skin": "b87a50", "hair": "1a1018"},
		{"coat": "c8503a", "trim": "ffe0a8", "legs": "6a3428", "skin": "a0683e", "hair": "3a2018"},
	]
	crowd_paths = [
		[Vector3(2.5, 0, 56), Vector3(2, 0, 20), Vector3(-9, 0, 8), Vector3(2.5, 0, 24)],
		[Vector3(-36, 0, 1.5), Vector3(-13, 0, 1), Vector3(-11.5, 0, -5), Vector3(-9, 0, -9), Vector3(-14, 0, -1.5)],
		[Vector3(36, 0, -1.5), Vector3(13, 0, 1), Vector3(10.5, 0, 7), Vector3(8, 0, 11), Vector3(14, 0, 0)],
		[Vector3(-2, 0, -40), Vector3(-2, 0, -16), Vector3(10, 0, -9), Vector3(2, 0, -18)],
		[Vector3(11, 0, 9), Vector3(-10, 0, 10), Vector3(-10, 0, -2), Vector3(-11.5, 0, -4.5), Vector3(-12, 0, -8), Vector3(11, 0, -9), Vector3(11.5, 0, -3.5), Vector3(11.5, 0, 6.5)],
		[Vector3(-2.6, 0, 20), Vector3(-2.6, 0, 50)],
	]


func block(pos: Vector3, size: Vector3, face: Vector3, dome := false) -> void:
	var r := kit.rng
	var c := SAND.lerp([Color("f6cc90"), Color("dc945a"), Color("f0b880")][r.randi() % 3], 0.6)
	kit.box("toon", pos, size, c, 0, true)
	kit.box("toon", pos, size + Vector3(0.4, 0.9 - size.y, 0.4), c.darkened(0.2))
	kit.box("toon", pos + Vector3.UP * (size.y - 0.1), Vector3(size.x + 0.4, 0.4, size.z + 0.4), c.lightened(0.15))
	var x := -size.x * 0.5
	while x <= size.x * 0.5:
		for s: float in [-1.0, 1.0]:
			kit.box("toon", pos + Vector3(x, size.y + 0.3, s * size.z * 0.5), Vector3(0.7, 0.7, 0.4), c.lightened(0.1))
		x += 1.5
	if size.y > 7:
		var s2 := Vector3(size.x * 0.6, r.randf_range(3, 5), size.z * 0.6)
		var p2 := pos + Vector3(r.randf_range(-1, 1), size.y, r.randf_range(-1, 1))
		kit.box("toon", p2, s2, c.lightened(0.08))
		kit.box("toon", p2 + Vector3.UP * s2.y, Vector3(s2.x + 0.3, 0.3, s2.z + 0.3), c.darkened(0.1))
		if dome:
			_dome(p2 + Vector3.UP * (s2.y + 0.3), s2.x * 0.42)
	elif dome:
		_dome(pos + Vector3.UP * (size.y + 0.3), minf(size.x, size.z) * 0.38)
	var side := Vector3.UP.cross(face).normalized()
	var yaw := atan2(face.x, face.z)
	var w := absf(side.x) * size.x + absf(side.z) * size.z
	var fr := pos + face * (absf(face.x) * size.x + absf(face.z) * size.z) * 0.5
	var n := maxi(1, int(w / 3.2))
	for i in n:
		var b := fr + side * ((i + 0.5) / n - 0.5) * w
		if i == n / 2:
			_arch(b, yaw, 1.5, 2.6, INDIGO.darkened(0.35))
		else:
			_arch(b + Vector3.UP * 0.9, yaw, 0.9, 1.5, Color("3a2050"))
		if size.y > 6:
			_arch(b + Vector3.UP * 4.4, yaw, 0.9, 1.6, Color("ffcf7a") if r.randf() < 0.45 else Color("3a2050"), r.randf() < 0.45)
		if r.randf() < 0.6:
			for j in 3:
				kit.beam("toon", b + side * (j - 1) * 0.8 + Vector3.UP * (size.y - 0.9) - face * 0.2, b + side * (j - 1) * 0.8 + Vector3.UP * (size.y - 0.9) + face * 0.6, 0.18, Color("8a5234"))
	if r.randf() < 0.6:
		var col := [INDIGO, Color("d8403a"), Color("f4c03a"), Color("1a9a9a")][r.randi() % 4] as Color
		var a := fr + Vector3.UP * 3.5
		for j in 5:
			var l0 := side * (-2.0 + j * 0.8)
			var l1 := side * (-1.2 + j * 0.8)
			var o := face * 1.9 - Vector3.UP * 0.7
			var cc := col if j % 2 == 0 else Color("fff2d8")
			kit.quad("toon", a + o + l0, a + o + l1, a + l1, a + l0, cc)
			kit.quad("toon", a + l0, a + l1, a + o + l1, a + o + l0, cc.darkened(0.3))


func _arch(b: Vector3, yaw: float, w: float, h: float, col: Color, lit := false) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var s := Vector3.UP.cross(f)
	var mat := "glow" if lit else "toon"
	kit.box("toon", b + f * 0.02, Vector3(w + 0.4, h, 0.1), Color("fbe0b0"), yaw)
	kit.box(mat, b + f * 0.06, Vector3(w, h, 0.1), col, yaw)
	for i in 6:
		var a0 := PI * i / 6.0
		var a1 := PI * (i + 1) / 6.0
		var c := b + Vector3.UP * h
		for k: Array in [[w * 0.5 + 0.2, 0.07, Color("fbe0b0"), "toon"], [w * 0.5, 0.112, col, mat]]:
			kit.tri(k[3], c + f * k[1], c + f * k[1] + s * cos(a0) * k[0] + Vector3.UP * sin(a0) * k[0], c + f * k[1] + s * cos(a1) * k[0] + Vector3.UP * sin(a1) * k[0], k[2])


func _dome(p: Vector3, r: float) -> void:
	kit.cyl("toon", p, r * 1.05, r * 1.05, 0.5, Color("fbe0b0"), 14)
	var cols := [Color("3a2ab8"), Color("5a4ae8"), Color("7a8cff"), Color("a8c8ff")]
	for i in 5:
		var a0 := PI * 0.5 * i / 5.0
		var a1 := PI * 0.5 * (i + 1) / 5.0
		kit.lathe("toon", p + Vector3.UP * 0.5, [Vector2(cos(a0) * r, sin(a0) * r * 1.1), Vector2(maxf(0.01, cos(a1) * r), sin(a1) * r * 1.1)], cols[mini(i, 3)], 14)
	kit.beam("toon", p + Vector3.UP * (r * 1.1 + 0.4), p + Vector3.UP * (r * 1.1 + 1.6), 0.12, Color("ffd400"))
	kit.ball("glow", p + Vector3.UP * (r * 1.1 + 1.7), 0.2, Color("ffe08a"))


func _palm(p: Vector3, h: float) -> void:
	var prev := p
	var lean := Vector3(kit.rng.randf_range(-0.9, 0.9), 0, kit.rng.randf_range(-0.9, 0.9))
	for i in range(1, 7):
		var t := i / 6.0
		var q := p + Vector3.UP * h * t + lean * t * t
		kit.beam("toon", prev, q, 0.36 - t * 0.14, Color("9a6238") if i % 2 == 0 else Color("84502c"))
		prev = q
	kit.collider(p + Vector3.UP, Vector3(0.5, 2, 0.5))
	for i in 9:
		var a := TAU * i / 9.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-sin(a), 0, cos(a)) * 0.34
		var m := prev + d * 1.5 + Vector3.UP * 0.55
		var e := prev + d * 3.0 - Vector3.UP * 0.7
		var g := Color("3a9a4a") if i % 2 == 0 else Color("56b44e")
		for flip: float in [1.0, -1.0]:
			kit.tri("toon", prev, m + s * flip, m - s * flip, g if flip > 0 else g.darkened(0.25))
			kit.tri("toon", m - s * flip, m + s * flip, e, g if flip > 0 else g.darkened(0.25))


func _plaza() -> void:
	# the oasis ring and the Eye, a lens that burns a slow mark around the plaza each day
	kit.lathe("toon", Vector3.ZERO, [Vector2(7.5, 0), Vector2(7.5, 0.7), Vector2(6.8, 0.7), Vector2(6.8, 0.2)], Color("fbe0b0"), 28)
	kit.cyl("water", Vector3(0, 0.2, 0), 6.8, 6.8, 0.15, Color.WHITE, 28)
	kit.collider(Vector3(0, 1, 0), Vector3(14, 2, 8))
	kit.collider(Vector3(0, 1, 0), Vector3(8, 2, 14))
	kit.collider(Vector3(0, 1, 0), Vector3(11, 2, 11))
	kit.lathe("toon", Vector3(0, 0.2, 0), [Vector2(2.4, 0), Vector2(2.1, 1.4), Vector2(1.3, 1.9), Vector2(1.1, 4.2), Vector2(1.6, 4.6)], Color("f0b880"), 8)
	_lens = Node3D.new()
	_lens.position = Vector3(0, 9.4, 0)
	add_child(_lens)
	var k := WorldKit.new(_lens)
	for i in 32:
		var a0 := TAU * i / 32.0
		var a1 := TAU * (i + 1) / 32.0
		var p0 := Vector3(cos(a0), sin(a0), 0)
		var p1 := Vector3(cos(a1), sin(a1), 0)
		k.beam("toon", p0 * 4.6, p1 * 4.6, 0.5, Color("ffd400") if i % 4 == 0 else Color("c8863a"))
		k.tri("glass", Vector3(0, 0, 0.5), p0 * 4.4, p1 * 4.4, Color(0.5, 0.65, 1.0, 0.42))
		k.tri("glass", Vector3(0, 0, -0.5), p0 * 4.4, p1 * 4.4, Color(0.8, 0.7, 1.0, 0.3))
	for s: float in [-1.0, 1.0]:
		k.beam("toon", Vector3(s * 4.8, 0, 0), Vector3(s * 1.2, -5.2, 0), 0.45, Color("c8863a"))
	k.commit()
	_lens.get_node("Collision").queue_free()
	for i in 8:
		var a := TAU * i / 8.0 + PI / 8
		_palm(Vector3(cos(a) * 11.5, 0, sin(a) * 11.5), kit.rng.randf_range(5.5, 7.5))
	var cols := [Color("d8403a"), INDIGO, Color("f4c03a"), Color("1a9a9a")]
	for i in 8:
		# carpets and glassware laid out for sale
		var a := TAU * i / 8.0
		if i % 2 == 0:
			continue
		var p := Vector3(cos(a) * 14.0, 0.05, sin(a) * 14.0)
		kit.box("toon", p, Vector3(3.4, 0.05, 2.2), cols[i / 2], -a + PI / 2)
		kit.box("toon", p + Vector3.UP * 0.02, Vector3(2.8, 0.05, 1.6), Color("ffe8b8"), -a + PI / 2)
		kit.box("toon", p + Vector3.UP * 0.04, Vector3(2.3, 0.05, 1.1), cols[(i / 2 + 1) % 4], -a + PI / 2)
		for j in 5:
			var q := p + Basis(Vector3.UP, -a + PI / 2) * Vector3(-1.0 + j * 0.5, 0.06, kit.rng.randf_range(-0.3, 0.3))
			kit.lathe("toon", q, [Vector2(0.05, 0), Vector2(0.17, 0.16), Vector2(0.06, 0.34), Vector2(0.1, 0.46)], [Color("7a8cff"), Color("ff8ab0"), Color("6ae0d0"), Color("ffd05a")][j % 4], 8)


func _streets() -> void:
	var r := kit.rng
	for s: float in [-1.0, 1.0]:
		var face := Vector3(-s, 0, 0)
		for z: float in [22.0, 32.0, 42.0, 53.0]:
			block(Vector3(s * 11.5, 0, z), Vector3(11, r.randf_range(5, 11), 9.4), face, r.randf() < 0.5)
		for z: float in [-22.0, -32.0]:
			block(Vector3(s * 11.5, 0, z), Vector3(11, r.randf_range(5, 11), 9.4), face, r.randf() < 0.5)
		for x: float in [25.0, 36.0]:
			block(Vector3(s * x, 0, 10), Vector3(10, r.randf_range(6, 12), 11), Vector3.FORWARD, true)
			block(Vector3(s * x, 0, -10), Vector3(10, r.randf_range(6, 12), 11), Vector3.BACK, x < 30)
		block(Vector3(s * 46, 0, 0), Vector3(9, 9, 10), face, true)
		_palm(Vector3(s * 20.5, 0, 5), 6)
	# shade cloth strung between roofs
	var cols := [Color("d8403a"), INDIGO, Color("f4c03a"), Color("fff2d8"), Color("1a9a9a")]
	for i in 8:
		var z := 20.0 + i * 4.6
		var c := cols[i % 5] as Color
		var a := Vector3(-6, 6.4, z)
		var b := Vector3(6, 5.6 + (i % 3) * 0.6, z + 0.6)
		for j in 8:
			var t0 := j / 8.0
			var t1 := (j + 1) / 8.0
			var p0 := a.lerp(b, t0) - Vector3.UP * 4.4 * t0 * (1 - t0)
			var p1 := a.lerp(b, t1) - Vector3.UP * 4.4 * t1 * (1 - t1)
			var w := Vector3(0, 0, 2.7)
			kit.quad("toon", p0 + w, p1 + w, p1, p0, c)
			kit.quad("toon", p0, p1, p1 + w, p0 + w, c.darkened(0.2))
	# gate
	for s: float in [-1.0, 1.0]:
		kit.lathe("toon", Vector3(s * 7, 0, 61), [Vector2(2.1, 0), Vector2(1.6, 9), Vector2(2.0, 9.4), Vector2(2.0, 10.4)], SAND, 10)
		kit.collider(Vector3(s * 7, 3, 61), Vector3(3.4, 6, 3.4))
		_dome(Vector3(s * 7, 10.4, 61), 1.7)
	kit.box("toon", Vector3(0, 7.6, 61), Vector3(12, 1.8, 1.2), SAND.lightened(0.15))
	kit.label("OCHRE", Vector3(0, 8.5, 60.35), PI, 1.5, INDIGO)
	kit.label("OCHRE", Vector3(0, 8.5, 61.65), 0, 1.5, INDIGO)


func _works() -> void:
	var z := -62.0
	var brick := Color("a85a40")
	kit.box("toon", Vector3(0, 0, z), Vector3(34, 11, 14), brick, 0, true)
	for i in 7:
		var x := -15.0 + i * 5.0
		kit.tri("toon", Vector3(x - 2.5, 11, z + 7), Vector3(x + 2.5, 11, z + 7), Vector3(x + 2.5, 14, z + 7), brick.darkened(0.1))
		kit.quad("toon", Vector3(x - 2.5, 11, z + 7), Vector3(x + 2.5, 14, z + 7), Vector3(x + 2.5, 14, z - 7), Vector3(x - 2.5, 11, z - 7), Color("6a3a3a"))
		kit.quad("glow", Vector3(x + 2.52, 11, z + 7), Vector3(x + 2.52, 11, z - 7), Vector3(x + 2.52, 14, z - 7), Vector3(x + 2.52, 14, z + 7), Color("ff8a3a"))
		if i != 3:
			_arch(Vector3(x, 0.8, z + 7), 0, 2.2, 3.8, Color("ff8a2a"), true)
			for j in 3:
				kit.box("toon", Vector3(x - 0.7 + j * 0.7, 0.8, z + 7.15), Vector3(0.1, 4.8, 0.06), Color("4a2428"))
	_arch(Vector3(0, 0, z + 7.1), 0, 5.0, 4.6, Color("2a1018"))
	kit.box("glow", Vector3(0, 0, z + 7.3), Vector3(3.4, 4.4, 0.05), Color("7a1a08"))
	for s: float in [-1.0, 1.0]:
		for x: float in [9.0, 14.0]:
			kit.lathe("toon", Vector3(s * x, 10, z - 3), [Vector2(2.0, 0), Vector2(1.3, 20), Vector2(1.7, 20.4), Vector2(1.7, 21.5)], brick.lightened(0.05), 10)
			kit.lathe("toon", Vector3(s * x, 25, z - 3), [Vector2(1.62, 0), Vector2(1.55, 1.2)], Color("fbe0b0"), 10)
		kit.light(Vector3(s * 7, 3, z + 10), Color("ff8a3a"), 2.5, 13.0)
	kit.label("PARTITION OFFICE", Vector3(0, 9.3, z + 7.15), 0, 1.0, Color("f4f4f4"))
	kit.label("ANNEALING WORKS", Vector3(0, 8.0, z + 7.15), 0, 1.4, Color("ffd8a0"))
	for s: float in [-1.0, 1.0]:
		block(Vector3(s * 20, 0, -44), Vector3(14, 8, 12), Vector3(-s, 0, 0), true)


func _far() -> void:
	var r := kit.rng
	for i in 26:
		var a := TAU * i / 26.0 + r.randf_range(-0.1, 0.1)
		var d := r.randf_range(120, 200)
		var rad := r.randf_range(38, 66)
		kit.ball("toon", Vector3(cos(a) * d, -rad * 0.16, sin(a) * d), rad, Color("e8a860").lightened(r.randf() * 0.15), 0.32, 6, 14)
	for i in 30:
		var a := TAU * i / 30.0
		var d := r.randf_range(64, 84)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		if absf(p.x) < 24 and p.z < 0:
			continue
		block(p, Vector3(r.randf_range(9, 14), r.randf_range(6, 15), r.randf_range(9, 14)), Vector3(-signf(p.x), 0, 0) if absf(p.x) > absf(p.z) else Vector3(0, 0, -signf(p.z)), r.randf() < 0.5)
	# mesas and a half-buried ring of glass
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var p := Vector3(cos(a), 0, sin(a)) * 215.0
		kit.lathe("toon", p, [Vector2(30, 0), Vector2(22, 26), Vector2(21, 40), Vector2(18, 42)], Color("c8684a").lerp(Color("e89a6a"), r.randf()), 9)
	for i in 16:
		var a0 := PI * i / 16.0
		var a1 := PI * (i + 1) / 16.0
		kit.beam("toon", Vector3(-70 + cos(a0) * 34, sin(a0) * 34, -130), Vector3(-70 + cos(a1) * 34, sin(a1) * 34, -130), 4.0, Color("8a9cff"))


func _people() -> void:
	person("samira", Vector3(-9.5, 0, 9.5), -2.4, "the glassmaker", [["", "oc_samira"]], {}, "join_samira")
	person("", Vector3(9.3, 0, -10.5), 0.8, "the carpet seller", [["", "oc_carpet_1"], ["ochre_clear", "oc_carpet_2"]], {"kind": "robe", "pose": "wave", "coat": "1a9a9a", "trim": "ffe08a", "legs": "0e5a5a", "skin": "9a623c", "hair": "fff2d8"})
	person("", Vector3(3.5, 0, -40), 0.2, "the Works foreman", [["", "oc_foreman_1"], ["join_samira", "oc_foreman_2"], ["ochre_clear", "oc_foreman_3"]], {"kind": "worker", "pose": "relax", "coat": "6a4a40", "trim": "ff8a2a", "legs": "3a2824", "skin": "c88a60", "hair": "2a1a14"})
	person("", Vector3(-19, 0, -2.6), 0.0, "the water carrier", [["", "oc_water_1"], ["ochre_clear", "oc_water_2"]], {"kind": "robe", "pose": "look", "coat": "f4ead8", "trim": "4ad0d8", "legs": "b89868", "skin": "7a4a2c", "hair": "4ad0d8"})
	person("", Vector3(4.3, 0, 47), -0.3, "the clerk in grey", [["", "oc_clerk_1"], ["ochre_clear", "oc_clerk_2"]], {"kind": "coat", "pose": "phone", "coat": "7a7d88", "trim": "ffffff", "legs": "5a5d66", "skin": "e0c0a0", "hair": "4a4a52"})
	person("elin", Vector3(13.2, 0, 3.6), 2.0, "???", [["", "oc_elin_1"], ["ochre_clear", "oc_elin_2"]], {}, "join_elin")


func _animate(delta: float) -> void:
	if _lens:
		_lens.rotate_y(delta * 0.18)
