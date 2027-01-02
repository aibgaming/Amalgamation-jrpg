extends CityBase
## Ocean city: piers, hulls turned into houses, and a lighthouse that points the wrong way at night.

const CELL := 4.0
const DECK := Color("b07a52")
## Walkable boards, 4 m squares. x = 0 is column 12.
const PLAN: PackedStringArray = [
	"           ###           ",
	"           ###           ",
	"           ###           ",
	"            #            ",
	"            #            ",
	"            #            ",
	"   ####     #     ####   ",
	"   ####     #     ####   ",
	"   ##################    ",
	"     #   #######   #     ",
	"     #   #######   #     ",
	"  ####   #######   ####  ",
	"  #####################  ",
	"  ####   #######   ####  ",
	"     #   #######   #     ",
	"     #      #      #     ",
	"     #####  #  #####     ",
	"         #  #  #         ",
	"         #######         ",
	"            #            ",
	"          #####          ",
	"          #####          ",
	"            #            ",
	"            #            ",
	"           ###           ",
	"           ###           ",
]
const ROW0 := -54.0
var _boats: Array[Node3D] = []
var _beam: Node3D
var _gulls: Array[Node3D] = []
var _t := 0.0


func _init() -> void:
	place = &"undertow"
	spawn = Vector3(0, 0.1, 43)
	gate_pos = Vector3(0, 0, 47)
	post_pos = Vector3(-7, 0, 28)
	post_yaw = PI / 2
	dungeon_pos = Vector3(0, 0, -52)
	dungeon_exit = Vector3(0, 0.1, -44)
	dungeon_flag = "ut_harbour"
	auto_scenes = [["", "ut_arrive", "ut_arrive"], ["undertow_clear", "ut_after_done", "ut_after"]]


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("0e6ac0"), "mid": Color("4ab8e0"), "horizon": Color("d8fff0"), "disc_color": Color("ffffff"), "disc_dir": Vector3(0.5, 0.75, -1.0), "disc_size": 0.06, "stars": 0.0, "cloud_color": Color("ffffff"), "cloud_amount": 0.5},
		"ambient": Color("90c8d8"), "ambient_energy": 0.75, "sun": Color("fff8e0"), "sun_energy": 1.0, "sun_dir": Vector3(0.45, 0.9, 0.3),
		"fog": Color("b8f0ec"), "fog_begin": 60.0, "fog_end": 280.0, "fog_amount": 0.75, "glow": 0.3, "saturation": 1.08,
	}


func board(x: int, y: int) -> bool:
	return y >= 0 and y < PLAN.size() and x >= 0 and x < PLAN[y].length() and PLAN[y][x] == "#"


func at(x: float, y: float) -> Vector3:
	return Vector3((x - 12) * CELL, 0, ROW0 + y * CELL)


func _build() -> void:
	kit.add_material("water", "water", {"deep": Color("0a78a0"), "shallow": Color("2ac8c4"), "foam": Color("e8fffa"), "emissive": 0.12, "scale": 0.11, "swell": 0.1, "speed": 0.7})
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	plane.subdivide_width = 120
	plane.subdivide_depth = 120
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.position.y = -1.7
	sea.material_override = kit.materials["water"]
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	_decks()
	_homes()
	_plaza()
	_lighthouse()
	_terminal()
	_floating()
	_far()
	crowd_kinds = ["raincoat", "worker", "jacket", "dress", "boy", "elder"]
	crowd_looks = [
		{"coat": "ffffff", "trim": "ff7a66", "legs": "2a6a80", "skin": "8a5638", "hair": "1a1a20"},
		{"coat": "12a8a8", "trim": "fff0e0", "legs": "0e4a56", "skin": "c08a60", "hair": "ff7a66"},
		{"coat": "ffc04a", "trim": "12a8a8", "legs": "3a4a5a", "skin": "6a4028", "hair": "2a1a14"},
	]
	crowd_paths = [
		[Vector3(0, 0, 42), Vector3(0, 0, 26), Vector3(1.5, 0, 19.5), Vector3(4, 0, 18), Vector3(1.5, 0, 19.5), Vector3(0, 0, 30)],
		[Vector3(-13, 0, -18), Vector3(-13, 0, -18.5), Vector3(-13, 0, -19), Vector3(12, 0, -19), Vector3(13, 0, -19), Vector3(13, 0, -18), Vector3(13, 0, -17.5), Vector3(12, 0, 2), Vector3(-12, 0, 2)],
		[Vector3(-36, 0, -6), Vector3(-12, 0, -6), Vector3(-28, 0, -6)],
		[Vector3(36, 0, -6), Vector3(16, 0, -6), Vector3(28, 0, -6)],
		[Vector3(-28, 0, -26), Vector3(-21, 0, -23), Vector3(-16, 0, -22), Vector3(24, 0, -22), Vector3(0, 0, -22), Vector3(-23, 0, -23.5)],
		[Vector3(0, 0, -34), Vector3(0, 0, -18), Vector3(-8, 0, -10), Vector3(0, 0, -26)],
		[Vector3(-28, 0, 6), Vector3(-28, 0, -6), Vector3(-20, 0, -6), Vector3(-26.5, 0, -4.5), Vector3(-28, 0, 2)],
	]


func _decks() -> void:
	var r := kit.rng
	for y in PLAN.size():
		for x in PLAN[y].length():
			if not board(x, y):
				continue
			var c := at(x, y)
			for i in 5:
				var col := DECK.lightened(r.randf_range(-0.06, 0.12)) if r.randf() > 0.1 else DECK.darkened(0.2)
				kit.box("toon", c + Vector3(0, -0.22, -1.6 + i * 0.8), Vector3(4.02, 0.22, 0.76), col)
			kit.beam("toon", c + Vector3(-1.9, -0.35, -2), c + Vector3(-1.9, -0.35, 2), 0.3, Color("7a5038"))
			kit.beam("toon", c + Vector3(1.9, -0.35, -2), c + Vector3(1.9, -0.35, 2), 0.3, Color("7a5038"))
			if (x + y) % 2 == 0:
				kit.cyl("toon", c + Vector3(1.7, -4, 1.7), 0.24, 0.24, 3.8, Color("6a4432"), 7)
				kit.cyl("toon", c + Vector3(1.7, -1.9, 1.7), 0.3, 0.3, 0.5, Color("2a8a78"), 7)
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if board(x + d.x, y + d.y):
					continue
				var n := Vector3(d.x, 0, d.y)
				var s := Vector3.UP.cross(n)
				var e := c + n * 1.9
				kit.collider(e + n * 0.2 + Vector3.UP, Vector3(4, 3, 0.3), atan2(n.x, n.z), true)
				for k: float in [-1.9, 0.0]:
					kit.beam("toon", e + s * k, e + s * k + Vector3.UP * 1.0, 0.13, Color("fff4e4"))
				kit.cable(e - s * 1.9 + Vector3.UP * 0.95, e + Vector3.UP * 0.95, 0.06, Color("ff7a66"), 0.07)
				kit.cable(e + Vector3.UP * 0.95, e + s * 2.1 + Vector3.UP * 0.95, 0.06, Color("ff7a66"), 0.07)
			if (x * 5 + y * 3) % 17 == 0:
				_lantern_pole(c + Vector3(1.6, 0, 1.6))


func _lantern_pole(p: Vector3) -> void:
	kit.beam("toon", p, p + Vector3.UP * 3.4, 0.14, Color("7a5038"))
	kit.beam("toon", p + Vector3.UP * 3.3, p + Vector3(-0.8, 3.3, 0), 0.1, Color("7a5038"))
	kit.ball("glow", p + Vector3(-0.8, 2.85, 0), 0.26, Color("ffd88a"), 1.2, 5, 8)


func hut(pos: Vector3, size: Vector3, face: Vector3, wall: Color, roof: Color) -> void:
	var yaw := atan2(face.x, face.z)
	var b := Basis(Vector3.UP, yaw)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.cyl("toon", pos + b * Vector3(x * size.x * 0.42, -4, z * size.z * 0.42), 0.26, 0.26, 4.2, Color("6a4432"), 7)
	kit.box("toon", pos + Vector3.DOWN * 0.25, Vector3(size.x + 1.0, 0.3, size.z + 1.0), DECK.darkened(0.1), yaw)
	kit.box("toon", pos, size, wall, yaw, true)
	for i in int(size.y / 0.6):
		kit.box("toon", pos + Vector3.UP * (i * 0.6 + 0.55), Vector3(size.x + 0.05, 0.05, size.z + 0.05), wall.darkened(0.16), yaw)
	kit.gable("toon", pos + Vector3.UP * size.y, Vector3(size.x, size.x * 0.36, size.z), roof, yaw, 0.6)
	var f := pos + face * size.z * 0.5
	kit.box("toon", f, Vector3(1.3, 2.3, 0.14), Color("fff8ec"), yaw)
	kit.box("toon", f + face * 0.05, Vector3(1.0, 2.1, 0.12), roof.darkened(0.1), yaw)
	for s: float in [-0.33, 0.33]:
		for y: float in ([1.0, 3.7] if size.y > 4.8 else [1.0]):
			var w := f + b.x * s * size.x + Vector3.UP * y
			kit.cyl("toon", w, 0.01, 0.01, 0.01, Color.WHITE, 3)
			kit.box("toon", w, Vector3(1.2, 1.2, 0.12), Color("fff8ec"), yaw)
			kit.box("glow", w + face * 0.04 + Vector3.UP * 0.14, Vector3(0.9, 0.92, 0.1), Color("3aa0b8") * 0.8, yaw)
			kit.box("toon", w + face * 0.1 + Vector3.UP * 0.14, Vector3(0.07, 0.92, 0.06), Color("fff8ec"), yaw)
	if kit.rng.randf() < 0.6:
		# life ring by the door
		for i in 10:
			var a0 := TAU * i / 10.0
			var a1 := TAU * (i + 1) / 10.0
			var c := f + b.x * 1.25 + Vector3.UP * 2.3 + face * 0.12
			kit.beam("toon", c + b.x * cos(a0) * 0.35 + Vector3.UP * sin(a0) * 0.35, c + b.x * cos(a1) * 0.35 + Vector3.UP * sin(a1) * 0.35, 0.15, Color("ff5a4a") if i % 5 < 2 else Color("ffffff"))


func _homes() -> void:
	var walls := [Color("fff0dc"), Color("9ae0dc"), Color("ffc8b4"), Color("ffe48a"), Color("b8d8f4")]
	var roofs := [Color("ff7a66"), Color("12a0a4"), Color("2a6a9a"), Color("e85a70")]
	var list := [
		[at(3.6, 4.2), Vector3.BACK], [at(6.5, 5.7), Vector3.BACK], [at(18.6, 4.2), Vector3.BACK], [at(21.3, 4.2), Vector3.BACK],
		[at(0.2, 12), Vector3.RIGHT], [at(23.8, 12), Vector3.LEFT], [at(2.8, 9.1), Vector3.BACK], [at(21.4, 9.1), Vector3.BACK],
		[at(3, 14.9), Vector3.FORWARD], [at(21, 14.9), Vector3.FORWARD], [at(7.2, 14.2), Vector3.LEFT], [at(17, 14.2), Vector3.RIGHT],
		[at(7.2, 10.2), Vector3.LEFT], [at(17, 10.2), Vector3.RIGHT], [at(7.5, 20.3), Vector3.RIGHT], [at(17, 20.6), Vector3.LEFT],
		[at(6.6, 18.4), Vector3.FORWARD], [at(17.6, 18.3), Vector3.FORWARD],
	]
	for i in list.size():
		var big := kit.rng.randf() < 0.45
		hut(list[i][0], Vector3(5.4, 5.6 if big else 3.5, 4.6), list[i][1], walls[i % 5], roofs[(i * 3) % 4])
	# the upturned hull everyone calls the town hall
	var h := at(12, 15.9) + Vector3(-9.5, 0, 0)
	var prev: Array[Vector3] = []
	for i in 9:
		var t := i / 8.0
		var w := sin(PI * clampf(t * 0.9 + 0.05, 0, 1)) * 3.0
		var ring: Array[Vector3] = []
		for j in 7:
			var a := PI * j / 6.0
			ring.append(h + Vector3(cos(a) * w, sin(a) * w * 1.3 - 0.2, -5 + t * 10) + Vector3(0, 0, 3))
		if not prev.is_empty():
			for j in 6:
				kit.quad("toon", prev[j], prev[j + 1], ring[j + 1], ring[j], Color("c85a4a") if j in [0, 5] else Color("2a5a70"))
				kit.quad("toon", ring[j], ring[j + 1], prev[j + 1], prev[j], Color("2a5a70"))
		prev = ring


func _plaza() -> void:
	var c := at(12, 11.5)
	# tidal bell over a round pool cut through the deck
	kit.lathe("toon", c, [Vector2(3.0, 0), Vector2(3.0, 0.7), Vector2(2.5, 0.7), Vector2(2.5, 0.1)], Color("fff4e4"), 18)
	kit.cyl("water", c + Vector3.UP * 0.1, 2.5, 2.5, 0.25, Color.WHITE, 18)
	kit.collider(c + Vector3.UP, Vector3(5, 2, 5))
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4
		kit.beam("toon", c + Vector3(cos(a) * 2.8, 0.5, sin(a) * 2.8), c + Vector3(0, 7.4, 0), 0.26, Color("ff7a66"))
	kit.lathe("toon", c + Vector3.UP * 3.9, [Vector2(1.25, 0), Vector2(0.95, 0.5), Vector2(0.7, 1.5), Vector2(0.2, 1.9)], Color("e8b84a"), 12)
	kit.beam("toon", c + Vector3.UP * 5.7, c + Vector3.UP * 7.3, 0.12, Color("7a5038"))
	kit.ball("toon", c + Vector3.UP * 3.8, 0.25, Color("a87a2a"))
	var cols := [Color("ff7a66"), Color("12a8a8"), Color("ffc04a"), Color("5a8ae0")]
	for i in 4:
		var p := at(9.15 + i * 1.9, 14.35)
		if i == 1 or i == 2:
			p = at([0, 9.2, 14.8, 0][i], 9.0)
		kit.box("toon", p, Vector3(2.8, 0.9, 1.1), Color("8a5a40"), 0, true)
		for x: float in [-1.3, 1.3]:
			kit.beam("toon", p + Vector3(x, 0, 0), p + Vector3(x, 2.6, 0), 0.1, Color("fff4e4"))
		for j in 6:
			var w := Vector3(0.5, 0, 0)
			for s: float in [-1.0, 1.0]:
				var t := p + Vector3(-1.5 + j * 0.5, 2.9, 0)
				var e := p + Vector3(-1.5 + j * 0.5, 2.3, s * 1.2)
				var cc := cols[i] as Color if j % 2 == 0 else Color("fff8ec")
				if s > 0:
					kit.quad("toon", e, e + w, t + w, t, cc)
				else:
					kit.quad("toon", t, t + w, e + w, e, cc)
				kit.quad("toon", t, t + w, e + w, e, cc.darkened(0.2)) if s > 0 else kit.quad("toon", e, e + w, t + w, t, cc.darkened(0.2))
		for j in 6:
			# fish on ice
			kit.ball("toon", p + Vector3(-1.1 + j * 0.44, 1.0, 0), 0.17, [Color("c8e8f0"), Color("ff9a86"), Color("7ac0d8")][j % 3], 0.6, 4, 6)
	for i in 6:
		var a := at(9, 9.0 + i) + Vector3(-1.5, 4.6, 0)
		var b := at(15, 9.0 + i) + Vector3(1.5, 4.6, 0)
		if i % 2 == 0:
			kit.beam("toon", a - Vector3.UP * 4.6, a, 0.14, Color("7a5038"))
			kit.beam("toon", b - Vector3.UP * 4.6, b, 0.14, Color("7a5038"))
			kit.cable(a, b, 0.9, Color("7a5038"), 0.05)
			for j in 9:
				var t := (j + 0.5) / 9.0
				kit.ball("glow", a.lerp(b, t) - Vector3.UP * (3.6 * t * (1 - t) + 0.3), 0.2, [Color("ffd88a"), Color("ff9a86"), Color("8af0e8")][j % 3], 1.2, 4, 7)


func _lighthouse() -> void:
	var p := at(12, 21) + Vector3(21, -1.5, 2)
	for i in 9:
		kit.ball("toon", p + Vector3(cos(i * 0.7) * 5, -0.4, sin(i * 0.7) * 5), kit.rng.randf_range(2, 3.2), Color("8a8a90").darkened(kit.rng.randf() * 0.2), 0.7, 4, 7)
	for i in 6:
		var y := i * 3.6
		kit.lathe("toon", p + Vector3.UP * y, [Vector2(3.4 - i * 0.28, 0), Vector2(3.4 - (i + 1) * 0.28, 3.6)], Color("ffffff") if i % 2 == 0 else Color("ff6a58"), 14)
	var t := p + Vector3.UP * 21.6
	kit.cyl("toon", t, 2.7, 2.7, 0.4, Color("2a5a70"), 14)
	kit.cyl("glow", t + Vector3.UP * 0.4, 1.3, 1.3, 2.2, Color("fff0a0"), 10)
	for i in 8:
		var a := TAU * i / 8.0
		kit.beam("toon", t + Vector3(cos(a) * 1.7, 0.4, sin(a) * 1.7), t + Vector3(cos(a) * 1.7, 2.7, sin(a) * 1.7), 0.12, Color("2a5a70"))
	kit.cyl("toon", t + Vector3.UP * 2.6, 2.1, 0.0, 1.8, Color("ff6a58"), 14)
	_beam = Node3D.new()
	_beam.position = t + Vector3.UP * 1.5
	add_child(_beam)
	var k := WorldKit.new(_beam)
	for s: float in [-1.0, 1.0]:
		k.quad("glass", Vector3(0, -0.5, 0), Vector3(s * 46, -3.5, 0), Vector3(s * 46, 3.5, 0), Vector3(0, 0.5, 0), Color(1.0, 0.96, 0.7, 0.13))
	k.commit()


func _terminal() -> void:
	# roofless ferry hall sinking at the end of the long pier
	var c := at(12, 1)
	var wall := Color("4a8a98")
	kit.box("toon", c + Vector3(0, 0, -9.5), Vector3(30, 11, 5), wall, 0, true)
	kit.lathe("toon", c + Vector3(0, 11, -9.5), [Vector2(7, 0), Vector2(6, 3), Vector2(3.5, 5.2), Vector2(0.01, 6)], Color("2a6a7a"), 16)
	for i in 9:
		var x := -13.0 + i * 3.25
		kit.box("toon", c + Vector3(x, 0, -6.8), Vector3(0.7, 9, 0.7), Color("e8f4f0"))
		if absf(x) > 3.3:
			kit.box("glow", c + Vector3(x + 1.6, 2.2, -6.95), Vector3(2.0, 5.2, 0.1), Color("0e6a78"))
	kit.box("toon", c + Vector3(0, 9, -6.8), Vector3(30, 1.3, 1.1), Color("e8f4f0"))
	kit.box("toon", c + Vector3(0, 0, -6.9), Vector3(5.4, 7, 0.3), Color("06222c"))
	kit.box("glow", c + Vector3(0, 0, -6.7), Vector3(4.2, 6, 0.1), Color("0a4a58"))
	kit.cyl("toon", c + Vector3(0, 11.4, -6.9), 1.6, 1.6, 0.1, Color("fff8ec"), 16)
	kit.label("FERRY TERMINAL", c + Vector3(0, 9.65, -6.2), 0, 1.0, Color("2a5a70"))
	kit.label("02:17", c + Vector3(0, 12.3, -6.9), 0, 1.4, Color("ff7a66"))
	for s: float in [-1.0, 1.0]:
		kit.light(c + Vector3(s * 3.5, 3, -4.5), Color("4af0e0"), 2.0, 9.0)
		kit.box("toon", c + Vector3(s * 12, -1, -3), Vector3(0.5, 8, 9), wall.darkened(0.15))
		kit.beam("toon", c + Vector3(s * 9, -2, 0), c + Vector3(s * 14, 7, -4), 0.5, Color("7a5038"))


func _boat(p: Vector3, yaw: float, col: Color, sail := false) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	_boats.append(n)
	var k := WorldKit.new(n)
	var L := 3.2
	var w := 1.1
	for s: float in [-1.0, 1.0]:
		var a := Vector3(-L * 0.8, 0.9, s * w)
		var b := Vector3(L * 0.4, 0.9, s * w)
		var nose := Vector3(L * 1.15, 1.2, 0)
		var a2 := Vector3(-L * 0.7, -0.3, s * w * 0.5)
		var b2 := Vector3(L * 0.4, -0.3, s * w * 0.5)
		if s > 0:
			k.quad("toon", a2, b2, b, a, col)
			k.tri("toon", b2, nose, b, col)
		else:
			k.quad("toon", b2, a2, a, b, col)
			k.tri("toon", nose, b2, b, col)
		k.beam("toon", a, b, 0.14, Color("fff8ec"))
		k.beam("toon", b, nose, 0.14, Color("fff8ec"))
	k.quad("toon", Vector3(-L * 0.8, 0.9, -w), Vector3(-L * 0.7, -0.3, -w * 0.5), Vector3(-L * 0.7, -0.3, w * 0.5), Vector3(-L * 0.8, 0.9, w), col.darkened(0.15))
	k.quad("toon", Vector3(-L * 0.75, 0.35, w), Vector3(L * 0.6, 0.35, w * 0.7), Vector3(L * 0.6, 0.35, -w * 0.7), Vector3(-L * 0.75, 0.35, -w), DECK)
	if sail:
		k.beam("toon", Vector3(0.2, 0, 0), Vector3(0.2, 6.5, 0), 0.14, Color("7a5038"))
		for f: float in [0.04, -0.04]:
			var q := [Vector3(0.05, 1.4, f), Vector3(-2.7, 1.5, f), Vector3(0.05, 6.3, f)]
			if f > 0:
				k.tri("toon", q[1], q[0], q[2], Color("fff8ec"))
			else:
				k.tri("toon", q[0], q[1], q[2], col.lightened(0.5))
	else:
		k.box("toon", Vector3(-0.9, 0.35, 0), Vector3(1.6, 1.3, 1.4), Color("fff8ec"))
		k.box("toon", Vector3(-0.9, 1.65, 0), Vector3(1.9, 0.14, 1.7), col)
	k.commit()
	n.get_node("Collision").queue_free()


func _floating() -> void:
	var cols := [Color("ff6a58"), Color("12a0a4"), Color("ffc04a"), Color("2a6a9a"), Color("e85a90")]
	var spots := [Vector3(9, 0, 22), Vector3(-12, 0, 35), Vector3(11, 0, 38), Vector3(-9, 0, -24), Vector3(9, 0, -26), Vector3(-34, 0, 8), Vector3(35, 0, 9), Vector3(-9, 0, -38), Vector3(-24, 0, 32), Vector3(10, 0, -37), Vector3(50, 0, -30), Vector3(-55, 0, -25), Vector3(-60, 0, 40), Vector3(62, 0, 50)]
	for i in spots.size():
		_boat(spots[i] + Vector3(0, -1.5, 0), kit.rng.randf() * TAU, cols[i % 5], i % 2 == 0)
	for i in 14:
		var g := Node3D.new()
		add_child(g)
		_gulls.append(g)
		var k := WorldKit.new(g)
		for s: float in [-1.0, 1.0]:
			k.tri("toon", Vector3(0, 0, 0.2), Vector3(s * 0.9, 0.25, -0.1), Vector3(0, 0, -0.25), Color.WHITE)
			k.tri("toon", Vector3(0, 0, -0.25), Vector3(s * 0.9, 0.25, -0.1), Vector3(0, 0, 0.2), Color("dce8f0"))
		k.commit()
		g.get_node("Collision").queue_free()


func _far() -> void:
	var r := kit.rng
	for i in 16:
		var a := TAU * i / 16.0 + r.randf_range(-0.15, 0.15)
		var d := r.randf_range(90, 190)
		var p := Vector3(cos(a) * d, -1.7, sin(a) * d)
		if i % 3 == 0:
			# drowned towers from some other world
			var h := r.randf_range(14, 34)
			kit.box("windows", p, Vector3(10, h, 10), Color("5a90a8"), r.randf(), false, Vector2(r.randf(), 0.06), "toon")
			kit.box("toon", p + Vector3(1, h, 1), Vector3(6, 3, 6), Color("6aa0b0"), 0.3)
			kit.ball("toon", p + Vector3(0, h, 0), 4, Color("4aa060"), 0.5, 5, 8)
		else:
			var rad := r.randf_range(9, 20)
			kit.ball("toon", p, rad, Color("f4e0a8"), 0.16, 5, 14)
			kit.ball("toon", p + Vector3.UP * 0.8, rad * 0.78, Color("58b070"), 0.4, 6, 12)
			for j in 5:
				var q := p + Vector3(r.randf_range(-0.5, 0.5) * rad, rad * 0.25, r.randf_range(-0.5, 0.5) * rad)
				kit.cyl("toon", q, 0.5, 0.3, 6, Color("8a5a3a"), 5)
				kit.ball("toon", q + Vector3.UP * 6.4, 2.6, Color("3a9a5a"), 0.5, 4, 7)
	# the wreck of the last ferry's sister, upright on a reef
	var w := Vector3(-70, -4, -90)
	kit.box("toon", w, Vector3(46, 13, 13), Color("3a5a68"), 0.35)
	kit.box("toon", w + Vector3(0, 9, 0), Vector3(46.5, 1.4, 13.4), Color("c85a4a"), 0.35)
	kit.box("windows", w + Vector3(-3, 13, 0), Vector3(30, 9, 10), Color("dce8e4"), 0.35, false, Vector2(0.4, 0.08), "toon")
	for i in 2:
		kit.cyl("toon", w + Vector3(-8 + i * 11, 22, 0), 2.4, 2.0, 8, Color("ff7a66"), 12)


func _people() -> void:
	person("", at(12, 7.3) + Vector3(1.2, 0, 0), PI - 0.5, "the harbourmaster", [["", "ut_harbour_1"], ["ut_harbour", "ut_harbour_2"], ["undertow_clear", "ut_harbour_3"]], {"kind": "coat", "pose": "look", "coat": "1a3a5a", "trim": "ffd400", "legs": "12283e", "skin": "8a5638", "hair": "ffffff"})
	person("", at(9.2, 9.65), 0.0, "the fishmonger", [["", "ut_fish_1"], ["undertow_clear", "ut_fish_2"]], {"kind": "worker", "pose": "work", "coat": "ff7a66", "trim": "fff8ec", "legs": "2a5a70", "skin": "c08a60", "hair": "2a1a14"})
	person("", at(4, 11.2), -1.0, "Grandmother Sol", [["", "ut_gran_1"], ["undertow_clear", "ut_gran_2"]], {"kind": "dress", "pose": "relax", "coat": "12a8a8", "trim": "ffc04a", "legs": "0e4a56", "skin": "7a4a30", "hair": "f0f4f8", "h": 0.9})
	person("", at(20.5, 12.6), 1.4, "the lighthouse keeper", [["", "ut_light_1"], ["undertow_clear", "ut_light_2"]], {"kind": "raincoat", "pose": "look", "coat": "ffe08a", "trim": "ff5a4a", "legs": "4a5a6a", "skin": "f0c8a8", "hair": "c85a2a", "h": 1.06})
	person("", at(13.3, 20.6), 0.4, "the ticket boy", [["", "ut_boy_1"], ["ut_harbour", "ut_boy_2"]], {"kind": "boy", "pose": "wave", "coat": "2a6a9a", "trim": "ffffff", "legs": "1a3a5a", "skin": "a0683e", "hair": "1a1018"})
	if WorldBridge.guest() == &"":
		person("elin", at(13.3, 0.6), 2.7, "???", [["", "ut_elin_1"], ["undertow_clear", "ut_elin_2"]], {}, "join_elin")


func _animate(delta: float) -> void:
	_t += delta
	for i in _boats.size():
		_boats[i].position.y = -1.5 + sin(_t * 1.1 + i * 1.7) * 0.16
		_boats[i].rotation.x = sin(_t * 0.9 + i) * 0.05
		_boats[i].rotation.z = cos(_t * 0.7 + i * 2.0) * 0.04
	if _beam:
		_beam.rotate_y(delta * 0.5)
	for i in _gulls.size():
		var a := _t * (0.14 + 0.012 * i) + i * 1.9
		var rad := 16.0 + (i * 7) % 30
		_gulls[i].position = Vector3(cos(a) * rad, 11.0 + i % 5 + sin(_t + i) * 0.8, sin(a) * rad)
		_gulls[i].rotation = Vector3(0, -a, sin(_t * 5.0 + i) * 0.25)
