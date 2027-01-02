extends CityBase
## Grass city: a mill town folded into wheat and orchards, with a red barn everyone avoids.

var _mills: Array[Node3D] = []
var _clear: Array = []


func _init() -> void:
	place = &"windrow"
	spawn = Vector3(0, 0.1, 54)
	gate_pos = Vector3(0, 0, 62)
	post_pos = Vector3(-6, 0, 30)
	post_yaw = PI / 2
	dungeon_pos = Vector3(0, 0, -52)
	dungeon_exit = Vector3(0, 0.1, -44)
	dungeon_flag = "join_bram"
	auto_scenes = [["", "wr_arrive", "wr_arrive"], ["windrow_clear", "wr_after_done", "wr_after"]]


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("2a86d8"), "mid": Color("7cc4f0"), "horizon": Color("fff0c8"), "disc_color": Color("fff8d8"), "disc_dir": Vector3(-0.6, 0.5, -1.0), "disc_size": 0.08, "stars": 0.0, "cloud_color": Color("ffffff"), "cloud_amount": 0.45},
		"ambient": Color("a8c4e0"), "ambient_energy": 0.7, "sun": Color("fff0c8"), "sun_energy": 1.0, "sun_dir": Vector3(-0.6, 0.85, 0.5),
		"fog": Color("d8ecd8"), "fog_begin": 60.0, "fog_end": 260.0, "fog_amount": 0.7, "glow": 0.25, "saturation": 1.08,
	}


func _build() -> void:
	ground({"color_a": Color("5a9e3e"), "color_b": Color("6cb046"), "tile": 400.0, "line": 0.0, "patch_scale": 0.06})
	kit.add_material("path", "ground", {"color_a": Color("d8bc86"), "color_b": Color("e4cc9a"), "tile": 1.6, "line": 0.05, "patch_scale": 0.3})
	kit.add_material("water", "water", {"deep": Color("2a78b8"), "shallow": Color("5ac0e0"), "swell": 0.02, "scale": 0.35})
	var main := [Vector3(0, 0, 66), Vector3(1, 0, 46), Vector3(-1, 0, 28), Vector3(0, 0, 10), Vector3(0, 0, -12), Vector3(1, 0, -30), Vector3(0, 0, -54)]
	path(main, 5.5)
	path([Vector3(0, 0, 4), Vector3(18, 0, 4), Vector3(34, 0, 9)], 3.6)
	path([Vector3(0, 0, 4), Vector3(-16, 0, 0), Vector3(-34, 0, 3)], 3.6)
	kit.cyl("path", Vector3(0, 0.01, 4), 12, 12, 0.03, Color.WHITE, 28)
	_clear = [main, [Vector3(0, 0, 4), Vector3(18, 0, 4), Vector3(34, 0, 9)], [Vector3(0, 0, 4), Vector3(-16, 0, 0), Vector3(-34, 0, 3)]]
	_square()
	_houses()
	_river()
	_orchard()
	_fields()
	_barn()
	_far()
	_grass()
	bounds(-44, -53, 46, 64)
	drift(140, Vector3(40, 5, 50), Vector3(0, 5, 5), Color("fff8d0"), 0.06, Vector3(1.2, 0.15, 0.4), 9.0)
	crowd_kinds = ["worker", "dress", "elder", "boy", "jacket", "girl"]
	crowd_looks = [
		{"coat": "d8a04a", "trim": "fff2c4", "legs": "6a4a30", "skin": "e0b08c", "hair": "8a4a24"},
		{"coat": "5a8ab8", "trim": "ffffff", "legs": "4a3a30", "skin": "a87048", "hair": "2a1a14"},
		{"coat": "c85a4a", "trim": "f4e6c0", "legs": "3a4a5a", "skin": "f0c8a8", "hair": "e0c070"},
	]
	crowd_paths = [
		[Vector3(3, 0, 50), Vector3(1.5, 0, 20), Vector3(7.5, 0, 10), Vector3(8, 0, 6), Vector3(7.5, 0, 11), Vector3(1.5, 0, 24)],
		[Vector3(-30, 0, 2.5), Vector3(-10, 0, 3), Vector3(-5, 0, 11), Vector3(-14, 0, 0)],
		[Vector3(30, 0, 8), Vector3(9, 0, 4), Vector3(4, 0, -4), Vector3(16, 0, 3.5)],
		[Vector3(-2, 0, -24), Vector3(-2, 0, -6), Vector3(4, 0, 11), Vector3(6, 0, 11), Vector3(3.5, 0, 11), Vector3(1, 0, -10)],
		[Vector3(-8, 0, 8), Vector3(7.5, 0, 7), Vector3(8, 0, 9), Vector3(7, 0, -2), Vector3(-7, 0, -2.5), Vector3(-8, 0, -2)],
	]


func cottage(pos: Vector3, size: Vector3, yaw: float, roof: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var f := b.z
	var s := b.x
	var wall := Color("f6ead0")
	var wood := Color("7a5236")
	kit.box("toon", pos, Vector3(size.x + 0.3, 0.7, size.z + 0.3), Color("a89c8a"), yaw)
	kit.box("toon", pos, size, wall, yaw, true)
	kit.gable("toon", pos + Vector3.UP * size.y, Vector3(size.x, size.x * 0.42, size.z), roof, yaw, 0.7)
	for e: float in [-1.0, 1.0]:
		for g: float in [-1.0, 1.0]:
			kit.box("toon", pos + s * e * size.x * 0.5 + f * g * size.z * 0.5, Vector3(0.28, size.y, 0.28), wood, yaw)
		var fp := pos + f * e * (size.z * 0.5 + 0.02)
		kit.box("toon", fp + Vector3.UP * (size.y - 0.25), Vector3(size.x, 0.25, 0.14), wood, yaw)
		kit.box("toon", fp + Vector3.UP * size.y * 0.52, Vector3(size.x, 0.18, 0.12), wood, yaw)
		for w: float in [-0.3, 0.3]:
			for y: float in ([1.0, size.y * 0.52 + 0.7] if size.y > 4.4 else [1.0]):
				var wp := fp + s * w * size.x + Vector3.UP * y
				kit.box("toon", wp, Vector3(1.15, 1.25, 0.12), wood, yaw)
				kit.box("glow", wp + f * e * 0.05 + Vector3.UP * 0.12, Vector3(0.9, 1.0, 0.08), Color("8ec8e8") * 0.62, yaw)
				kit.box("toon", wp + f * e * 0.09 + Vector3.UP * 0.12, Vector3(0.07, 1.0, 0.07), wall, yaw)
				kit.box("toon", wp + f * e * 0.22 - Vector3.UP * 0.25, Vector3(1.2, 0.28, 0.4), Color("8a5a3c"), yaw)
				for i in 4:
					kit.ball("toon", wp + f * e * 0.24 + s * (i * 0.28 - 0.42) + Vector3.UP * 0.12, 0.16, [Color("ff6a7a"), Color("ffd84a"), Color("ffffff"), Color("d080ff")][(i + int(size.x)) % 4], 1.0, 4, 6)
	var d := pos + f * (size.z * 0.5 + 0.05)
	kit.box("toon", d, Vector3(1.2, 2.2, 0.16), wood.darkened(0.2), yaw)
	kit.box("toon", d + f * 0.05, Vector3(0.95, 2.0, 0.14), roof.lightened(0.12), yaw)
	kit.box("toon", pos + s * size.x * 0.28 - f * size.z * 0.15 + Vector3.UP * size.y, Vector3(0.9, size.x * 0.42 + 1.0, 0.9), Color("a89c8a"), yaw)


func mill(pos: Vector3, h: float, yaw: float, solid := true) -> void:
	var r := h * 0.24
	kit.lathe("toon", pos, [Vector2(r, 0), Vector2(r * 0.94, h * 0.12), Vector2(r * 0.6, h)], Color("fff4dc"), 12)
	kit.lathe("toon", pos + Vector3.UP * h * 0.1, [Vector2(r * 1.02, 0), Vector2(r * 0.99, h * 0.05)], Color("c8583e"), 12)
	kit.lathe("toon", pos + Vector3.UP * h, [Vector2(r * 0.72, 0), Vector2(r * 0.66, h * 0.07), Vector2(0.01, h * 0.24)], Color("c8583e"), 12)
	if solid:
		kit.collider(pos + Vector3.UP * 3, Vector3(r * 1.7, 6, r * 1.7))
	var f := Vector3(sin(yaw), 0, cos(yaw))
	kit.box("toon", pos + f * r * 0.97, Vector3(1.3, 2.3, 0.2), Color("7a5236"), yaw)
	for y: float in [0.45, 0.7]:
		kit.box("toon", pos + f * r * (1.0 - y * 0.42) + Vector3.UP * h * y, Vector3(0.9, 1.1, 0.2), Color("5a8ab0"), yaw)
	var hub := Node3D.new()
	hub.position = pos + Vector3.UP * h * 1.03 + f * r * 0.85
	hub.rotation.y = yaw
	add_child(hub)
	_mills.append(hub)
	var k := WorldKit.new(hub)
	k.cyl("toon", Vector3(0, -0.3, 0), 0.4, 0.4, 0.6, Color("7a5236"), 8)
	var L := h * 0.62
	for i in 4:
		var a := TAU * i / 4.0
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-sin(a), cos(a), 0)
		k.beam("toon", Vector3.ZERO, d * L, 0.2, Color("7a5236"))
		var w := L * 0.24
		k.quad("toon", d * L * 0.18, d * L * 0.97, d * L * 0.97 + s * w, d * L * 0.18 + s * w, Color("fffaf0"))
		k.quad("toon", d * L * 0.18 + s * w, d * L * 0.97 + s * w, d * L * 0.97, d * L * 0.18, Color("e8dcc0"))
		for j in 6:
			var t := lerpf(0.18, 0.97, j / 5.0)
			k.beam("toon", d * L * t, d * L * t + s * w, 0.09, Color("7a5236"))
	k.commit()
	hub.get_node("Collision").queue_free()


func _square() -> void:
	# the well, and an enormous old tree nobody planted
	kit.lathe("toon", Vector3(5.5, 0, 9), [Vector2(1.4, 0), Vector2(1.4, 0.9), Vector2(1.1, 0.9), Vector2(1.1, 0.5)], Color("b0a492"), 10)
	kit.collider(Vector3(5.5, 0.6, 9), Vector3(2.6, 1.2, 2.6))
	for s: float in [-1.2, 1.2]:
		kit.beam("toon", Vector3(5.5 + s, 0.8, 9), Vector3(5.5 + s, 3.0, 9), 0.18, Color("7a5236"))
	kit.gable("toon", Vector3(5.5, 2.9, 9), Vector3(2.8, 0.9, 1.8), Color("c8583e"))
	_tree(Vector3(-4, 0, -1), 3.4, [Color("3f8a3a"), Color("5aa644"), Color("7cc052")])
	kit.lathe("toon", Vector3(-4, 0, -1), [Vector2(3.0, 0), Vector2(3.0, 0.5), Vector2(2.5, 0.5)], Color("b0a492"), 14)
	for i in 5:
		var x := 9.0 + i * 3.6
		var z := -1.6 if i % 2 == 0 else 9.4
		_stall(Vector3(x + 4, 0, z), 0.0 if i % 2 == 0 else PI, [Color("e0584a"), Color("4a90c8"), Color("f0b83a"), Color("6ab04a"), Color("c86ab0")][i])
	# bunting from the tree to the roofs
	for t: Vector3 in [Vector3(-15, 6, 11), Vector3(13, 6, 16), Vector3(14, 6, -8), Vector3(-15, 6, -10)]:
		var a := Vector3(-4, 8, -1)
		kit.cable(a, t, 1.2, Color("f4e6c0"), 0.04)
		for i in 11:
			var u := (i + 0.5) / 11.0
			var p := a.lerp(t, u) + Vector3.DOWN * 4.8 * u * (1 - u)
			var d := (t - a).normalized() * 0.28
			var c := [Color("ff6a5a"), Color("ffd84a"), Color("5ab8e8"), Color("ffffff")][i % 4] as Color
			kit.tri("toon", p - d, p + Vector3.DOWN * 0.6, p + d, c)
			kit.tri("toon", p + d, p + Vector3.DOWN * 0.6, p - d, c.darkened(0.1))


func _stall(p: Vector3, yaw: float, col: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	kit.box("toon", p, Vector3(2.8, 0.9, 1.2), Color("9a6a44"), yaw, true)
	for x: float in [-1.35, 1.35]:
		kit.beam("toon", p + b * Vector3(x, 0, -0.6), p + b * Vector3(x, 2.7, -0.6), 0.1, Color("7a5236"))
		kit.beam("toon", p + b * Vector3(x, 0, 0.7), p + b * Vector3(x, 2.3, 0.7), 0.1, Color("7a5236"))
	for j in 6:
		var x0 := -1.6 + j * 0.533
		var a := p + b * Vector3(x0, 2.75, -0.8)
		var c := p + b * Vector3(x0, 2.2, 1.1)
		var w := b.x * 0.533
		var cc := col if j % 2 == 0 else Color("fff6e4")
		kit.quad("toon", c, c + w, a + w, a, cc)
		kit.quad("toon", a, a + w, c + w, c, cc.darkened(0.25))
	for j in 8:
		kit.ball("toon", p + b * Vector3(-1.1 + j * 0.31, 1.03, kit.rng.randf_range(-0.3, 0.3)), 0.16, [Color("e04a3a"), Color("f0a83a"), Color("8ac04a")][j % 3], 1.0, 4, 6)


func _houses() -> void:
	var roofs := [Color("c8583e"), Color("d88a3c"), Color("5a7a9a"), Color("b0484a")]
	var list := [
		[Vector3(-13, 0, 44), Vector3(8, 4.8, 7), PI / 2], [Vector3(13, 0, 48), Vector3(7, 3.6, 7), -PI / 2],
		[Vector3(12.5, 0, 34), Vector3(8, 5.0, 7), -PI / 2], [Vector3(-14, 0, 20), Vector3(8, 5.0, 7), PI / 2 + 0.2],
		[Vector3(14, 0, 21), Vector3(7, 3.8, 7), -PI / 2 - 0.3], [Vector3(-15, 0, -13), Vector3(9, 5.2, 7), 0.5],
		[Vector3(14, 0, -13), Vector3(8, 4.8, 7), -0.5], [Vector3(-27, 0, 12), Vector3(7, 3.8, 6), PI],
		[Vector3(28, 0, 16), Vector3(8, 4.8, 7), PI - 0.2], [Vector3(-29, 0, -9), Vector3(8, 4.8, 7), 0.0], [Vector3(-24, 0, 34), Vector3(7, 3.8, 6), 0.8],
	]
	for i in list.size():
		cottage(list[i][0], list[i][1], list[i][2], roofs[i % 4])
	mill(Vector3(-21, 0, 52), 14, 0.9)
	mill(Vector3(27, 0, -8), 17, -0.5)
	mill(Vector3(-37, 0, 22), 16, 1.2)
	# laundry
	kit.beam("toon", Vector3(8, 0, 40), Vector3(8, 2.6, 40), 0.12, Color("7a5236"))
	kit.beam("toon", Vector3(8, 0, 45), Vector3(8, 2.6, 45), 0.12, Color("7a5236"))
	kit.cable(Vector3(8, 2.5, 40), Vector3(8, 2.5, 45), 0.15, Color("fff6e4"), 0.03)
	for i in 5:
		kit.box("toon", Vector3(8, 1.3, 40.6 + i * 0.95), Vector3(0.04, 1.05, 0.7), [Color("ffffff"), Color("ff8a7a"), Color("8ac8f0"), Color("ffe08a"), Color("ffffff")][i])


func _tree(p: Vector3, s: float, cols: Array, fruit := false) -> void:
	kit.cyl("toon", p, 0.28 * s, 0.17 * s, 1.5 * s, Color("7a5236"), 7)
	kit.collider(p + Vector3.UP, Vector3(0.5 * s, 2, 0.5 * s))
	var r := kit.rng
	for i in 5:
		var a := TAU * i / 5.0
		var o := Vector3(cos(a) * 0.62, 1.75 + (i % 2) * 0.35, sin(a) * 0.62) * s
		kit.ball("toon", p + o, 0.72 * s, cols[i % cols.size()], 0.85, 5, 8)
	kit.ball("toon", p + Vector3.UP * 2.5 * s, 0.8 * s, cols[-1], 0.85, 5, 8)
	if fruit:
		for i in 9:
			var a := r.randf() * TAU
			kit.ball("toon", p + Vector3(cos(a) * 1.25, r.randf_range(1.4, 2.3), sin(a) * 1.25) * s, 0.13, Color("e83a3a"), 1.0, 4, 6)


func _river() -> void:
	var z := -24.0
	kit.box("water", Vector3(0, 0, z), Vector3(200, 0.06, 7), Color.WHITE)
	for s: float in [-1.0, 1.0]:
		for i in 40:
			var x := -60.0 + i * 3.0 + kit.rng.randf_range(-0.8, 0.8)
			if absf(x) < 4.5:
				continue
			kit.ball("toon", Vector3(x, 0.05, z + s * 3.6), kit.rng.randf_range(0.5, 0.95), Color("b0a492").darkened(kit.rng.randf_range(0, 0.2)), 0.7, 4, 7)
		kit.collider(Vector3(-25, 1, z + s * 3.2), Vector3(43, 2, 0.8))
		kit.collider(Vector3(25, 1, z + s * 3.2), Vector3(43, 2, 0.8))
		kit.collider(Vector3(s * 3.4, 1, z), Vector3(0.5, 2, 7.5))
		for i in 6:
			kit.beam("toon", Vector3(s * 3.2, 0, z - 4 + i * 1.6), Vector3(s * 3.2, 1.2, z - 4 + i * 1.6), 0.2, Color("7a5236"))
		kit.beam("toon", Vector3(s * 3.2, 1.15, z - 4.2), Vector3(s * 3.2, 1.15, z + 4.2), 0.2, Color("8a6244"))
	for i in 17:
		kit.box("toon", Vector3(0, 0.05, z - 4 + i * 0.5), Vector3(6.4, 0.12, 0.44), Color("a87a50").darkened((i % 3) * 0.07))


func _orchard() -> void:
	for i in 4:
		for j in 3:
			_tree(Vector3(24 + i * 5.2, 0, 30 + j * 6.0), 1.5, [Color("4a9a3a"), Color("62ae44"), Color("88c452")], true)
	for i in 12:
		kit.beam("toon", Vector3(20.5, 0, 25.5 + i * 1.8), Vector3(20.5, 1.1, 25.5 + i * 1.8), 0.14, Color("8a6244"))
	kit.beam("toon", Vector3(20.5, 0.9, 25.5), Vector3(20.5, 0.9, 45.3), 0.12, Color("8a6244"))
	kit.label("OSTROW ORCHARD", Vector3(20.2, 1.75, 29), -PI / 2, 0.5, Color("fff6e4"))
	kit.box("toon", Vector3(20.4, 1.35, 29), Vector3(0.15, 0.8, 4.6), Color("7a5236"))


func _fields() -> void:
	# standing wheat on both sides of the road to the barn
	var xf: Array[Transform3D] = []
	var r := kit.rng
	for s: float in [-1.0, 1.0]:
		for i in 46:
			for j in 20:
				var p := Vector3(s * (7.0 + i * 0.72 + r.randf_range(-0.2, 0.2)), 0, -31.0 - j * 1.0 + r.randf_range(-0.3, 0.3))
				xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.9, 2.6)), p))
		kit.collider(Vector3(s * 23, 1, -41), Vector3(33, 2, 21))
	kit.scatter(WorldKit.blade_mesh(0.09, 0.75), foliage_material(Color("b8862e"), Color("ffe07a"), 0.22), xf)
	# scarecrow, facing the wrong way
	var p := Vector3(11, 0, -34)
	kit.beam("toon", p, p + Vector3.UP * 3.2, 0.14, Color("7a5236"))
	kit.beam("toon", p + Vector3(-1.1, 2.4, 0), p + Vector3(1.1, 2.4, 0), 0.12, Color("7a5236"))
	kit.cyl("toon", p + Vector3.UP * 1.5, 0.5, 0.3, 1.1, Color("5a4a6a"), 7)
	kit.ball("toon", p + Vector3.UP * 3.0, 0.32, Color("e8c878"))
	kit.cyl("toon", p + Vector3.UP * 3.15, 0.6, 0.0, 0.6, Color("6a4a2a"), 8)


func _barn() -> void:
	var z := -60.0
	var red := Color("b8483a")
	kit.box("toon", Vector3(0, 0, z), Vector3(20, 9, 13), red, 0, true)
	kit.gable("toon", Vector3(0, 9, z), Vector3(13, 6.5, 20), Color("6a3430"), PI / 2, 0.9)
	kit.tri("toon", Vector3(-10, 9, z + 6.52), Vector3(10, 9, z + 6.52), Vector3(0, 15, z + 6.52), red)
	for i in 20:
		kit.box("toon", Vector3(-9.5 + i, 0, z + 6.5), Vector3(0.07, 9, 0.07), red.darkened(0.3))
	for s: float in [-1.0, 1.0]:
		kit.box("toon", Vector3(s * 9.9, 0, z + 6.5), Vector3(0.5, 9, 0.3), Color("fff4dc"))
		kit.beam("toon", Vector3(s * 10, 9, z + 6.7), Vector3(0, 15, z + 6.7), 0.5, Color("fff4dc"))
		kit.box("toon", Vector3(s * 3.1, 0, z + 6.6), Vector3(0.4, 6, 0.3), Color("fff4dc"))
		kit.beam("toon", Vector3(s * 0.2, 0.2, z + 6.75), Vector3(s * 2.9, 5.8, z + 6.75), 0.3, Color("fff4dc"))
		kit.beam("toon", Vector3(s * 2.9, 0.2, z + 6.75), Vector3(s * 0.2, 5.8, z + 6.75), 0.3, Color("fff4dc"))
	kit.box("toon", Vector3(0, 0, z + 6.55), Vector3(6, 6, 0.2), Color("7a2c26"))
	kit.box("toon", Vector3(0, 6, z + 6.6), Vector3(6.8, 0.4, 0.3), Color("fff4dc"))
	kit.cyl("toon", Vector3(0, 9.4, z + 6.6), 1.2, 1.2, 0.01, Color("1a1018"), 12)
	kit.box("toon", Vector3(0, 9.0, z + 6.55), Vector3(2.4, 2.6, 0.2), Color("1a1018"))
	kit.box("glow", Vector3(0.5, 10.3, z + 6.7), Vector3(0.25, 0.25, 0.05), Color("ffe07a"))
	kit.box("glow", Vector3(-0.5, 10.3, z + 6.7), Vector3(0.25, 0.25, 0.05), Color("ffe07a"))
	kit.label("No. 9", Vector3(4.6, 3.4, z + 6.7), 0, 0.9, Color("fff4dc"))
	kit.lathe("toon", Vector3(14.5, 0, z), [Vector2(3.4, 0), Vector2(3.4, 15), Vector2(2.4, 17.2), Vector2(0.01, 18)], Color("c4ccd0"), 14)
	for y in 7:
		kit.lathe("toon", Vector3(14.5, 1 + y * 2.1, z), [Vector2(3.5, 0), Vector2(3.5, 0.2)], Color("8a949a"), 14)
	for i in 5:
		kit.cyl("toon", Vector3(-8 + i * 1.7, 0, z + 9 + (i % 2)), 0.85, 0.85, 1.2, Color("e8c058"), 10, true)


func _far() -> void:
	var r := kit.rng
	for ring in 3:
		for i in 15:
			var a := TAU * (i + r.randf()) / 15.0
			var d := 110.0 + ring * 55.0
			var rad := r.randf_range(34, 58)
			var c := Color("6cae4a").lerp(Color("a8d08a"), ring * 0.35).darkened(r.randf() * 0.12)
			kit.ball("toon", Vector3(cos(a) * d, -rad * 0.28, sin(a) * d), rad, c, 0.45 + ring * 0.1, 8, 16)
	for i in 7:
		var a := TAU * i / 7.0 + 0.5
		mill(Vector3(cos(a) * 88, 2, sin(a) * 88), r.randf_range(15, 22), atan2(-cos(a), -sin(a)), false)
	for i in 70:
		var a := r.randf() * TAU
		var d := r.randf_range(64, 92)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		kit.cyl("toon", p, 0.5, 0.3, 2.5, Color("7a5236"), 5)
		kit.ball("toon", p + Vector3.UP * 4.5, r.randf_range(2.4, 3.8), Color("4a9440").lightened(r.randf() * 0.15), 0.9, 5, 8)
	for i in 12:
		var p := Vector3(r.randf_range(-40, -26), 0, r.randf_range(44, 60))
		kit.ball("toon", p + Vector3.UP * 0.75, 0.55, Color("fffaf0"), 0.8, 5, 8)
		kit.ball("toon", p + Vector3(0.55, 1.0, 0), 0.22, Color("3a3230"), 1.0, 4, 6)
		for q: Vector2 in [Vector2(-0.25, -0.2), Vector2(0.25, -0.2), Vector2(-0.25, 0.2), Vector2(0.25, 0.2)]:
			kit.beam("toon", p + Vector3(q.x, 0, q.y), p + Vector3(q.x, 0.5, q.y), 0.1, Color("3a3230"))


func _near_path(p: Vector3) -> bool:
	if Vector2(p.x, p.z - 4).length() < 12.5:
		return true
	for line: Array in _clear:
		for i in line.size() - 1:
			var c := Geometry3D.get_closest_point_to_segment(p, line[i], line[i + 1])
			if c.distance_to(p) < 3.2:
				return true
	return absf(p.z + 24.0) < 4.2


func _grass() -> void:
	var r := kit.rng
	var xf: Array[Transform3D] = []
	var fl: Array[Transform3D] = []
	var fc: Array[Color] = []
	for i in 15000:
		var p := Vector3(r.randf_range(-50, 52), 0, r.randf_range(-30, 68))
		if _near_path(p):
			continue
		var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.6, 1.25)), p)
		xf.append(t)
		if i % 9 == 0:
			fl.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU), p + Vector3.UP * r.randf_range(0.35, 0.6)))
			fc.append([Color("ffffff"), Color("ffd84a"), Color("ff7a8a"), Color("b88aff")][r.randi() % 4])
	kit.scatter(WorldKit.blade_mesh(0.07, 0.55), foliage_material(Color("3f8a34"), Color("a8dc5a")), xf)
	var petal := SphereMesh.new()
	petal.radius = 0.09
	petal.height = 0.1
	petal.radial_segments = 6
	petal.rings = 3
	kit.scatter(petal, kit.materials["toon"], fl, fc)


func _people() -> void:
	person("bram", Vector3(18.3, 0, 24.5), -2.2, "the orchard keeper", [["", "wr_bram"]], {}, "join_bram")
	person("", Vector3(13, 0, 7.4), 0.0, "Widow Pell", [["", "wr_pell_1"], ["windrow_clear", "wr_pell_2"], ["ochre_clear", "wr_pell_3"]], {"kind": "dress", "pose": "relax", "coat": "4a3a5a", "trim": "f4e6c0", "legs": "2a2230", "skin": "f0c8a8", "hair": "dcdcdc", "h": 0.92})
	person("", Vector3(-7.5, 0, 6), -1.3, "the miller", [["", "wr_miller_1"], ["windrow_clear", "wr_miller_2"]], {"kind": "worker", "pose": "work", "coat": "fff6e4", "trim": "c8583e", "legs": "6a5040", "skin": "c08058", "hair": "3a2418"})
	person("", Vector3(3.6, 0, 47), 0.3, "the gate warden", [["", "wr_warden_1"], ["join_bram", "wr_warden_2"], ["windrow_clear", "wr_warden_3"]], {"kind": "jacket", "pose": "look", "coat": "5a7a4a", "trim": "ffd84a", "legs": "3a3228", "skin": "e0a884", "hair": "a85a2a"})
	person("", Vector3(-3.5, 0, -17), 2.6, "the girl with a stick", [["", "wr_girl_1"], ["windrow_clear", "wr_girl_2"]], {"kind": "girl", "pose": "look", "coat": "ff8a5a", "trim": "ffffff", "legs": "7a5236", "skin": "f0c8a8", "hair": "e8b84a"})
	person("elin", Vector3(-6.4, 0, -28.5), 2.4, "???", [["", "wr_elin_1"], ["windrow_clear", "wr_elin_2"]], {}, "join_elin")


func _animate(delta: float) -> void:
	for i in _mills.size():
		_mills[i].rotate_object_local(Vector3.BACK, delta * (0.5 + 0.07 * (i % 4)))
