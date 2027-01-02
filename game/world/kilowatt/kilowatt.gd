extends CityBase
## Neopunk city: an avenue, a wet plaza, a canal, a market alley, and Substation Zero behind it all.

const INK := Color("0e0b18")
const NEON: Array[Color] = [Color("ff2f8e"), Color("19e0ff"), Color("ffd400"), Color("9b4dff"), Color("2bff9a"), Color("ff6a2a")]
const SIGNS: Array[String] = ["NOODLE", "OPEN", "PAWN", "24H", "VOLT", "HOTEL", "KARAOKE", "RAMEN", "FUSES", "CLINIC", "ARCADE", "TEA", "REPAIR", "LOANS", "MERGE BAR", "SLEEP"]

var _train: Node3D
var _train_t := 0.0
var _rings: Array[Node3D] = []
var _rain: GPUParticles3D


func _init() -> void:
	place = "kilowatt"
	spawn = Vector3(0, 0.1, 52)
	gate_pos = Vector3(0, 0, 60)
	post_pos = Vector3(-6.2, 0, 42)
	post_yaw = PI / 2
	dungeon_pos = Vector3(0, 0, -59)
	dungeon_exit = Vector3(0, 0.1, -52)
	dungeon_flag = "join_maren"
	face_scene = "kw_intro"
	auto_scenes = [["", "intro_done", "kw_intro"], ["kilowatt_clear", "kw_after_done", "kw_after"]]


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("07061c"), "mid": Color("2a0f52"), "horizon": Color("c2267f"), "disc_color": Color("ffe9f4"), "disc_dir": Vector3(0.42, 0.5, -1.0), "disc_size": 0.13, "cloud_color": Color("5a2a86"), "cloud_amount": 0.42},
		"ambient": Color("8f80ee"), "ambient_energy": 1.5, "sun": Color("b4bcff"), "sun_energy": 2.2, "sun_dir": Vector3(0.5, 0.75, -0.6),
		"fog": Color("4a1a6a"), "fog_begin": 30.0, "fog_end": 210.0, "fog_amount": 0.85, "glow": 0.9, "glow_threshold": 0.85,
	}


func _build() -> void:
	ground({"color_a": Color("343050"), "color_b": Color("423a64"), "tile": 2.5, "wet": 0.85})
	_plaza()
	_avenue()
	_canal()
	_market()
	_substation()
	_rail()
	_skyline()
	_weather()
	bounds(-25.5, -60.5, 47, 62)
	crowd_kinds = ["raincoat", "hoodie", "jacket", "coat", "dress", "worker"]
	crowd_looks = [
		{"coat": "2c2748", "trim": "ff2f8e", "legs": "161326", "skin": "c99a78", "hair": "3a1a50"},
		{"coat": "1d3a4a", "trim": "19e0ff", "legs": "141824", "skin": "8a5a3c", "hair": "101018"},
		{"coat": "4a2438", "trim": "ffd400", "legs": "1e1522", "skin": "e6bd9c", "hair": "c23a6a"},
		{"coat": "33343f", "trim": "d8d8e6", "legs": "1a1a22", "skin": "b98860", "hair": "5a3a26"},
	]
	crowd_paths = [
		[Vector3(-4, 0, 56), Vector3(-5, 0, 24), Vector3(-15, 0, 12), Vector3(-15, 0, -14), Vector3(-7.5, 0, 7), Vector3(-5, 0, 24)],
		[Vector3(5, 0, 20), Vector3(4.5, 0, 50), Vector3(5, 0, 30)],
		[Vector3(18, 0, 1), Vector3(42, 0, 1.5), Vector3(30, 0, -1.5)],
		[Vector3(40, 0, -2), Vector3(16, 0, -3), Vector3(12, 0, -16), Vector3(16, 0, 2)],
		[Vector3(-16, 0, -18), Vector3(16, 0, -18), Vector3(16, 0, 14), Vector3(-16, 0, 16)],
		[Vector3(14, 0, 16), Vector3(-12, 0, 15), Vector3(-17, 0, -6), Vector3(10, 0, -17)],
		[Vector3(1.5, 0, -40), Vector3(-2, 0, -20), Vector3(-12, 0, -12), Vector3(-3, 0, -25.5), Vector3(-1, 0, -44)],
		[Vector3(26, 0, 2), Vector3(44, 0, 0), Vector3(34, 0, -2)],
	]


## A building with storefront, ledges, rooftop clutter and signs on the side facing `face_dir`.
func tower(pos: Vector3, size: Vector3, face_dir: Vector3, detail := true) -> void:
	var r := kit.rng
	var base := Color.from_hsv(r.randf_range(0.66, 0.8), r.randf_range(0.32, 0.5), r.randf_range(0.42, 0.62))
	var sid := Vector2(r.randf(), r.randf_range(0.25, 0.6))
	var h := size.y
	var ground_h := 4.2
	kit.box("toon", pos, Vector3(size.x, ground_h, size.z), base.darkened(0.35), 0, detail)
	var y := ground_h
	var tiers := 1 if h < 22 else r.randi_range(1, 3)
	var sx := size.x
	var sz := size.z
	for i in tiers:
		var th := (h - ground_h) / tiers
		th = snappedf(th, 3.0)
		kit.box("windows", pos + Vector3.UP * y, Vector3(sx, th, sz), base, 0, false, sid, "toon")
		kit.box("toon", pos + Vector3.UP * (y - 0.25), Vector3(sx + 0.5, 0.5, sz + 0.5), base.lightened(0.18))
		y += th
		sx *= 0.8
		sz *= 0.8
	kit.box("toon", pos + Vector3.UP * y, Vector3(sx / 0.8 + 0.4, 0.7, sz / 0.8 + 0.4), base.darkened(0.3))
	# roof clutter
	var top := pos + Vector3.UP * (y + 0.7)
	if r.randf() < 0.6:
		kit.cyl("toon", top + Vector3(sx * 0.2, 0, 0), 1.2, 1.2, 2.4, base.lightened(0.1), 8)
		kit.cyl("toon", top + Vector3(sx * 0.2, 2.4, 0), 1.35, 0.0, 0.9, base.darkened(0.2), 8)
	if r.randf() < 0.7:
		var ah := r.randf_range(4, 10)
		kit.beam("toon", top, top + Vector3.UP * ah, 0.16, INK)
		kit.box("glow", top + Vector3.UP * ah, Vector3(0.35, 0.35, 0.35), Color("ff3030"))
	var col := NEON[r.randi() % NEON.size()]
	if r.randf() < 0.5:
		kit.box("glow", pos + Vector3.UP * (y + 0.7), Vector3(sx / 0.8 + 0.5, 0.14, sz / 0.8 + 0.5), col)
	if not detail:
		return
	# street face
	var side := Vector3.UP.cross(face_dir).normalized()
	var half := (absf(face_dir.x) * size.x + absf(face_dir.z) * size.z) * 0.5
	var width := absf(side.x) * size.x + absf(side.z) * size.z
	var yaw := atan2(face_dir.x, face_dir.z)
	var front := pos + face_dir * half
	var n := maxi(1, int(width / 4.5))
	for i in n:
		var c := front + side * ((i + 0.5) / n - 0.5) * width
		var sc := NEON[r.randi() % NEON.size()]
		var warm := Color("ffc98a") if r.randf() < 0.6 else sc.lightened(0.5)
		kit.box("toon", c + Vector3.UP * 0.5, Vector3(3.5, 2.7, 0.14), INK, yaw)
		kit.box("glow", c + Vector3.UP * 0.7 + face_dir * 0.06, Vector3(3.1, 2.3, 0.06), Color(warm.r * 0.62, warm.g * 0.55, warm.b * 0.55), yaw)
		for j in 4:
			var bw := r.randf_range(0.25, 0.6)
			kit.box("toon", c + Vector3.UP * 0.7 + side * (j * 0.8 - 1.2) + face_dir * 0.1, Vector3(bw, r.randf_range(0.5, 1.7), 0.05), INK.lightened(0.07), yaw)
		if r.randf() < 0.65:
			var a := c + face_dir * 0.1 + Vector3.UP * 3.5
			var o := face_dir * 1.5 + Vector3.DOWN * 0.55
			for j in 6:
				var l0 := side * (-1.8 + j * 0.6)
				var l1 := side * (-1.2 + j * 0.6)
				kit.quad("toon", a + o + l0, a + o + l1, a + l1, a + l0, sc.darkened(0.2) if j % 2 == 0 else Color("ece6f5"))
		kit.box("sign", c + Vector3.UP * 3.55 + face_dir * 0.1, Vector3(3.0, 0.1, 0.1), sc, yaw, false, Vector2(r.randf(), 0))
	# hanging vertical sign
	if r.randf() < 0.85 and h > 14:
		var text := SIGNS[r.randi() % SIGNS.size()]
		var v := "\n".join(text.split(""))
		var sc2 := NEON[r.randi() % NEON.size()]
		var sh := text.length() * 1.05 + 0.5
		var along := side * width * r.randf_range(-0.38, 0.38)
		var sp := front + along + face_dir * 0.85 + Vector3.UP * r.randf_range(5.0, 7.0)
		kit.box("toon", sp, Vector3(0.24, sh, 1.3), INK, yaw)
		for e: float in [-0.68, 0.68]:
			kit.box("sign", sp + face_dir * e, Vector3(0.28, sh, 0.08), sc2, yaw, false, Vector2(r.randf(), 0))
		for s: float in [-1.0, 1.0]:
			var lb := kit.label(v, sp + side * s * 0.15 + Vector3.UP * sh * 0.5, yaw + s * PI / 2, 0.85, sc2.lightened(0.3), 1.3)
			lb.line_spacing = -22
			lb.visibility_range_end = 90.0
	# wall units and pipes
	for i in int(width / 3.0):
		var ac := front + side * r.randf_range(-0.45, 0.45) * width + Vector3.UP * r.randf_range(5, minf(h * 0.7, 18)) + face_dir * 0.25
		kit.box("toon", ac, Vector3(0.9, 0.6, 0.5), base.lightened(0.25), yaw)


func _plaza() -> void:
	kit.box("toon", Vector3(0, 0.0, 0), Vector3(13, 0.3, 13), Color("4d4470"))
	kit.box("glow", Vector3(0, 0.3, 0), Vector3(12.6, 0.03, 12.6), Color("ff2f8e"))
	kit.box("toon", Vector3(0, 0.3, 0), Vector3(12.2, 0.08, 12.2), Color("4d4470"))
	kit.collider(Vector3(0, 0.1, 0), Vector3(13, 0.5, 13))
	# the monument: a cracked coil holding a floating shard of another world
	kit.lathe("toon", Vector3(0, 0.35, 0), [Vector2(3.2, 0), Vector2(3.0, 0.6), Vector2(1.9, 0.9), Vector2(1.5, 2.2)], Color("625890"), 8)
	kit.collider(Vector3(0, 2, 0), Vector3(4.6, 4, 4.6))
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4
		var d := Vector3(cos(a), 0, sin(a))
		kit.beam("toon", d * 2.4 + Vector3.UP * 0.9, d * 3.6 + Vector3.UP * 5.0, 0.45, Color("7568a6"))
		kit.beam("toon", d * 3.6 + Vector3.UP * 5.0, d * 2.2 + Vector3.UP * 9.0, 0.35, Color("7568a6"))
		kit.box("glow", d * 2.2 + Vector3.UP * 9.0, Vector3(0.5, 0.5, 0.5), Color("19e0ff"))
	var ring_root := Node3D.new()
	ring_root.position = Vector3(0, 6, 0)
	add_child(ring_root)
	_rings.append(ring_root)
	var k := WorldKit.new(ring_root)
	k.cyl("glow", Vector3(0, -2.2, 0), 0.0, 1.25, 2.2, Color("19e0ff"), 6)
	k.cyl("glow", Vector3(0, 0, 0), 1.25, 0.0, 1.5, Color("b8f6ff"), 6)
	k.commit()
	for i in 3:
		var rr := Node3D.new()
		rr.position = Vector3(0, 5.2 + i * 0.9, 0)
		rr.rotation = Vector3(0.3 * i - 0.2, 0, 0.25 - 0.2 * i)
		add_child(rr)
		_rings.append(rr)
		var rk := WorldKit.new(rr)
		for j in 24:
			if j % 6 == 5:
				continue
			var a0 := TAU * j / 24.0
			var a1 := TAU * (j + 1) / 24.0
			var rad := 2.3 + i * 0.35
			rk.beam("glow", Vector3(cos(a0), 0, sin(a0)) * rad, Vector3(cos(a1), 0, sin(a1)) * rad, 0.09, NEON[i])
		rk.commit()
	kit.light(Vector3(0, 5, 0), Color("19e0ff"), 3.0, 18.0)
	# benches and planters
	for s: float in [-1.0, 1.0]:
		for z: float in [-5.0, 5.0]:
			kit.box("toon", Vector3(s * 10, 0, z), Vector3(1.2, 0.45, 4), Color("625890"), 0, true)
			kit.box("glow", Vector3(s * 10, 0.05, z), Vector3(1.3, 0.06, 4.1), Color("9b4dff"))
	# crosswalks
	for i in 9:
		kit.box("toon", Vector3(-5.6 + i * 1.4, 0, 20), Vector3(0.7, 0.03, 4), Color("d9d4ec"))
		kit.box("toon", Vector3(-5.6 + i * 1.4, 0, -20), Vector3(0.7, 0.03, 3), Color("d9d4ec"))
	for p: Vector3 in [Vector3(-8, 0, 17), Vector3(8, 0, 17), Vector3(-16, 0, -4), Vector3(16, 0, 9), Vector3(-8, 0, -19), Vector3(9, 0, -19)]:
		_lamp(p, NEON[kit.rng.randi() % 3])
	# towers around the plaza
	tower(Vector3(-33, 0, 14), Vector3(13, 34, 12), Vector3.RIGHT)
	tower(Vector3(-33, 0, 0), Vector3(13, 25, 13), Vector3.RIGHT)
	tower(Vector3(-33, 0, -14), Vector3(13, 46, 12), Vector3.RIGHT)
	tower(Vector3(14.5, 0, 28), Vector3(15, 30, 14), Vector3.FORWARD)
	tower(Vector3(-16, 0, 28), Vector3(16, 27, 14), Vector3.FORWARD)
	tower(Vector3(28, 0, 12), Vector3(18, 28, 12), Vector3.LEFT)
	tower(Vector3(28, 0, -14), Vector3(18, 38, 13), Vector3.LEFT)
	# big screen over the plaza
	var sp := Vector3(18.6, 13, 12)
	kit.box("toon", sp, Vector3(0.5, 8, 11), INK)
	kit.box("glow", sp + Vector3(-0.28, 0.3, 0), Vector3(0.05, 7.4, 10.4), Color("3a0f5c"))
	for i in 9:
		var hgt := kit.rng.randf_range(1.0, 5.5)
		kit.box("sign", sp + Vector3(-0.34, 0.5, -4.4 + i * 1.1), Vector3(0.05, hgt, 0.7), NEON[i % 2], 0, false, Vector2(kit.rng.randf(), 0))
	kit.label("POWER IS\nA PRIVILEGE", sp + Vector3(-0.42, 4.6, 0), -PI / 2, 1.5, Color.WHITE, 1.4)
	kit.light(Vector3(13, 14, 12), Color("ff2f8e"), 2.5, 20.0)


func _avenue() -> void:
	for z: float in [41.0, 54.0]:
		tower(Vector3(-15, 0, z + 0.5), Vector3(14, kit.rng.randf_range(20, 40), 12.4), Vector3.RIGHT)
		tower(Vector3(15, 0, z + 0.5), Vector3(14, kit.rng.randf_range(20, 40), 12.4), Vector3.LEFT)
	for i in 10:
		kit.box("glow", Vector3(0, 0.0, 24 + i * 4), Vector3(0.18, 0.02, 2.0), Color("c9a400"))
	for s: float in [-1.0, 1.0]:
		kit.box("toon", Vector3(s * 7.3, 0, 42), Vector3(1.6, 0.16, 36), Color("625890"))
		kit.box("glow", Vector3(s * 6.45, 0.06, 42), Vector3(0.06, 0.06, 36), NEON[0] if s < 0 else NEON[1])
		for z: float in [27.0, 37.0, 48.0]:
			_lamp(Vector3(s * 6.9, 0, z), NEON[0] if s < 0 else NEON[1])
	for i in 7:
		var z := 24.0 + i * 5.0
		kit.cable(Vector3(-8, 9 + i % 3, z), Vector3(8, 10 - i % 2, z + 2), 1.4)
	# gate arch
	kit.box("toon", Vector3(-7.2, 0, 59), Vector3(1.4, 11, 1.4), Color("625890"), 0, true)
	kit.box("toon", Vector3(7.2, 0, 59), Vector3(1.4, 11, 1.4), Color("625890"), 0, true)
	kit.box("toon", Vector3(0, 9.2, 59), Vector3(16, 2.2, 1.2), INK)
	kit.label("KILOWATT", Vector3(0, 10.3, 58.3), PI, 1.9, Color("ff2f8e"), 1.5)
	kit.label("KILOWATT", Vector3(0, 10.3, 59.7), 0, 1.9, Color("19e0ff"), 1.5)
	_vending(Vector3(7.6, 0.16, 33), -PI / 2, NEON[1])
	_vending(Vector3(7.6, 0.16, 34.3), -PI / 2, NEON[0])
	_vending(Vector3(-7.6, 0.16, 51), PI / 2, NEON[4])


func _lamp(p: Vector3, col: Color) -> void:
	kit.beam("toon", p, p + Vector3.UP * 5.2, 0.14, INK)
	kit.beam("toon", p + Vector3.UP * 5.2, p + Vector3(0.9 * -signf(p.x), 5.5, 0), 0.12, INK)
	kit.box("glow", p + Vector3(0.9 * -signf(p.x), 5.3, 0), Vector3(0.9, 0.12, 0.3), col.lightened(0.4))
	kit.light(p + Vector3(0.9 * -signf(p.x), 4.9, 0), col, 1.8, 11.0)


func _vending(p: Vector3, yaw: float, col: Color) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw))
	kit.box("toon", p, Vector3(1.1, 2.0, 0.8), col.darkened(0.45), yaw, true)
	kit.box("glow", p + f * 0.4 + Vector3.UP * 0.8, Vector3(0.9, 1.0, 0.03), Color("cfefff") * 0.8, yaw)
	var side := Vector3.UP.cross(f)
	for r in 3:
		for c in 5:
			kit.box("toon", p + f * 0.43 + Vector3.UP * (0.86 + r * 0.32) + side * (c * 0.17 - 0.34), Vector3(0.1, 0.2, 0.04), NEON[(r * 2 + c) % 6], yaw)


func _canal() -> void:
	kit.add_material("water", "water", {"deep": Color("0b1440"), "shallow": Color("3a1a86"), "foam": Color("ff6ab8"), "emissive": 0.55, "scale": 0.3, "swell": 0.03})
	# the ground plane is solid, so the canal is raised banks around a strip of water
	kit.box("water", Vector3(10, 0.0, -30), Vector3(90, 0.12, 9), Color.WHITE)
	for s: float in [-1.0, 1.0]:
		for seg: Array in [[-25.5, -4.0], [4.0, 47.0]]:
			var cx: float = (seg[0] + seg[1]) * 0.5
			var w: float = seg[1] - seg[0]
			kit.box("toon", Vector3(cx, 0, -30 + s * 4.8), Vector3(w, 0.9, 0.6), Color("625890"), 0, true)
			kit.box("glow", Vector3(cx, 0.9, -30 + s * 4.8), Vector3(w, 0.05, 0.12), Color("19e0ff"))
	# bridge, flat to walk, arched to look at
	kit.box("toon", Vector3(0, 0.05, -30), Vector3(8, 0.15, 11), Color("7568a6"))
	for s: float in [-1.0, 1.0]:
		kit.collider(Vector3(s * 4.1, 1, -30), Vector3(0.4, 2, 10))
		var prev := Vector3(s * 4, 0.3, -35)
		for i in range(1, 9):
			var t := i / 8.0
			var p := Vector3(s * 4, 0.3 + sin(t * PI) * 2.6, -35 + t * 10)
			kit.beam("toon", prev, p, 0.28, Color("ff2f8e").darkened(0.25))
			if i < 8:
				kit.beam("toon", p, Vector3(p.x, 0.1, p.z), 0.1, INK)
			prev = p
	for x: float in [-18.0, 14.0, 24.0]:
		_boat(Vector3(x, 0.1, -30 + kit.rng.randf_range(-2, 2)))
	for x: float in [-15.0, 12.0, 30.0]:
		_lamp(Vector3(x, 0, -23.8), NEON[1])


func _boat(p: Vector3) -> void:
	kit.box("toon", p, Vector3(5, 0.7, 1.8), Color("5a2a4a"))
	kit.box("toon", p + Vector3(-0.6, 0.7, 0), Vector3(2.4, 1.1, 1.5), Color("4d4470"))
	kit.box("glow", p + Vector3(-0.6, 1.0, 0), Vector3(2.0, 0.5, 1.56), Color("ffb45a"))
	kit.box("toon", p + Vector3(-0.6, 1.8, 0), Vector3(2.9, 0.12, 1.9), Color("ff2f8e"))


func _market() -> void:
	# covered alley running east from the plaza
	tower(Vector3(44, 0, 12.5), Vector3(14, 24, 13), Vector3.FORWARD)
	tower(Vector3(44, 0, -14), Vector3(14, 20, 13), Vector3.BACK)
	tower(Vector3(54, 0, 0), Vector3(14, 40, 18), Vector3.LEFT)
	var r := kit.rng
	for i in 6:
		var x := 21.5 + i * 4.0
		for s: float in [-1.0, 1.0]:
			var col := NEON[(i + (0 if s < 0 else 3)) % 6]
			var c := Vector3(x, 0, s * 4.6)
			kit.box("toon", c, Vector3(3.2, 0.95, 1.5), Color("8a4a52"), 0, true)
			kit.box("toon", c + Vector3(0, 0.95, 0), Vector3(3.4, 0.08, 1.7), Color("8a5a48"))
			for px: float in [-1.5, 1.5]:
				kit.beam("toon", c + Vector3(px, 0, s * 0.7), c + Vector3(px, 2.9, s * 0.7), 0.1, INK)
				kit.beam("toon", c + Vector3(px, 0, -s * 0.9), c + Vector3(px, 2.5, -s * 0.9), 0.1, INK)
			for j in 6:
				var a := c + Vector3(-1.8 + j * 0.6, 3.0, s * 0.9)
				var b := c + Vector3(-1.8 + j * 0.6, 2.45, -s * 1.3)
				var w := Vector3(0.6, 0, 0)
				var stripe := col if j % 2 == 0 else Color("f4eefc")
				if s > 0:
					kit.quad("toon", a, a + w, b + w, b, stripe)
					kit.quad("toon", b, b + w, a + w, a, stripe.darkened(0.3))
				else:
					kit.quad("toon", b, b + w, a + w, a, stripe)
					kit.quad("toon", a, a + w, b + w, b, stripe.darkened(0.3))
			for j in 7:
				kit.ball("toon", c + Vector3(-1.3 + j * 0.42, 1.13, r.randf_range(-0.4, 0.4)), 0.17, NEON[r.randi() % 6].darkened(0.1), 1.0, 4, 6)
			# paper lantern
			var lp := c + Vector3(0, 2.1, -s * 1.1)
			kit.ball("glow", lp, 0.24, Color("ff8a4a"), 1.2, 5, 8)
			if i % 2 == 0:
				kit.light(lp + Vector3(0, 0, -s * 0.5), Color("ff9a5a"), 1.6, 7.0)
	for i in 7:
		var x2 := 20.0 + i * 4.0
		kit.cable(Vector3(x2, 7, -6.5), Vector3(x2 + 1.5, 7, 6.5), 1.2)
		for j in 5:
			var t := (j + 0.5) / 5.0
			var p := Vector3(x2 + 1.5 * t, 7 - 4.8 * t * (1 - t) - 0.35, lerpf(-6.5, 6.5, t))
			kit.ball("glow", p, 0.2, NEON[(i + j) % 6], 1.25, 4, 6)
	kit.label("LOW TIDE MARKET", Vector3(18.9, 5.6, 0), -PI / 2, 1.1, Color("ffd400"), 1.5)
	kit.box("toon", Vector3(19.1, 4.8, 0), Vector3(0.25, 1.6, 11), INK)


func _substation() -> void:
	# forecourt and the great dark drum of Substation Zero
	var z := -62.0
	kit.box("toon", Vector3(0, 0, -47), Vector3(20, 0.06, 22), Color("4d4470"))
	kit.lathe("windows", Vector3(0, 0, z - 24), [Vector2(25, 0), Vector2(24, 26), Vector2(18, 34)], Color("4a4072"), 20)
	kit.lathe("toon", Vector3(0, 34, z - 24), [Vector2(19, 0), Vector2(19, 2), Vector2(8, 10), Vector2(6, 46), Vector2(0.01, 60)], Color("54488a"), 12)
	for i in 5:
		kit.lathe("glow", Vector3(0, 46 + i * 7, z - 24), [Vector2(8.6, 0), Vector2(8.6, 0.5)], Color("ffd400") if i % 2 == 0 else Color("ff2f8e"), 16)
	kit.box("toon", Vector3(0, 0, z), Vector3(26, 13, 4), Color("4a4072"), 0, true)
	kit.box("toon", Vector3(0, 0, z + 2.05), Vector3(7.5, 7, 0.4), INK)
	kit.box("glow", Vector3(0, 0, z + 2.3), Vector3(5.6, 5.8, 0.1), Color("2a1a04"))
	for i in 5:
		kit.beam("sign", Vector3(-3.3, 1.0 + i * 1.2, z + 2.4), Vector3(3.3, 1.6 + i * 1.2, z + 2.4), 0.1, Color("ffd400"))
	for s: float in [-1.0, 1.0]:
		kit.box("glow", Vector3(s * 3.5, 0, z + 2.3), Vector3(0.18, 6.6, 0.18), Color("ffd400"))
		for j in 3:
			var c := Vector3(s * (6.0 + j * 3.0), 0, -53 + j * 0.5)
			kit.box("toon", c, Vector3(1.8, 2.4, 1.8), Color("665a98"), 0, true)
			for q in 5:
				kit.cyl("toon", c + Vector3(0, 2.4 + q * 0.42, 0), 0.62 - q * 0.05, 0.62 - q * 0.05, 0.22, Color("c9b6e8"), 8)
				kit.cyl("toon", c + Vector3(0, 2.62 + q * 0.42, 0), 0.3, 0.3, 0.2, INK, 6)
			kit.ball("glow", c + Vector3(0, 4.8, 0), 0.3, Color("19e0ff"))
			kit.cable(c + Vector3(0, 4.8, 0), Vector3(s * (4.0 + j * 3.0), 12.5, z + 2), 1.2)
		kit.light(Vector3(s * 5, 4, -55), Color("ffd400"), 2.6, 14.0)
		for k2 in 6:
			kit.beam("toon", Vector3(s * 12, 0, -38 - k2 * 4), Vector3(s * 12, 3, -38 - k2 * 4), 0.12, INK)
		for y: float in [0.8, 1.9, 2.9]:
			kit.beam("toon", Vector3(s * 12, y, -37), Vector3(s * 12, y, -60), 0.07, Color("5a5080"))
		kit.collider(Vector3(s * 12, 2, -48), Vector3(0.3, 4, 24))
	kit.label("SUBSTATION ZERO", Vector3(0, 9.5, z + 2.1), 0, 1.7, Color("ffd400"), 1.4)
	kit.label("AUTHORISED SHIFTS ONLY", Vector3(0, 7.9, z + 2.1), 0, 0.6, Color.WHITE)
	tower(Vector3(-24, 0, -47), Vector3(22, 30, 22), Vector3.RIGHT)
	tower(Vector3(25, 0, -47), Vector3(24, 24, 22), Vector3.LEFT)


func _rail() -> void:
	# raised line along the west edge, with a train that never stops here
	var x := -22.5
	for i in 12:
		var z := 60.0 - i * 12.0
		if z < -20 or z > 34:
			continue
		kit.box("toon", Vector3(x, 0, z), Vector3(1.4, 8, 1.4), Color("625890"), 0, true)
		kit.box("toon", Vector3(x, 8, z), Vector3(5, 0.8, 1.8), Color("625890"))
	kit.box("toon", Vector3(x, 8.8, 0), Vector3(4.4, 0.5, 300), Color("4d4470"))
	for s: float in [-2.1, 2.1]:
		kit.box("glow", Vector3(x + s, 9.3, 0), Vector3(0.08, 0.08, 300), Color("9b4dff"))
	_train = Node3D.new()
	add_child(_train)
	var k := WorldKit.new(_train)
	for c in 5:
		var z2 := c * 11.0
		k.box("toon", Vector3(0, 0, z2), Vector3(3, 3, 10.4), Color("dcd6ee"))
		k.box("glow", Vector3(0, 1.3, z2), Vector3(3.06, 0.9, 9.6), Color("bff4ff"))
		k.box("toon", Vector3(0, 0.5, z2), Vector3(3.08, 0.35, 10.4), Color("ff2f8e"))
	k.commit()
	_train.position = Vector3(x, 9.35, 200)


func _skyline() -> void:
	var r := kit.rng
	for ring in 3:
		var rad := 85.0 + ring * 38.0
		var n := 26 + ring * 6
		for i in n:
			var a := TAU * (i + r.randf_range(-0.3, 0.3)) / n
			var p := Vector3(cos(a), 0, sin(a) * 1.05) * rad
			if absf(p.x) < 20 and p.z < 0 and ring == 0:
				continue
			tower(p, Vector3(r.randf_range(12, 20), r.randf_range(28, 62) + ring * 16, r.randf_range(12, 20)), Vector3.BACK, false)


func _weather() -> void:
	_rain = GPUParticles3D.new()
	_rain.amount = 900
	_rain.lifetime = 0.9
	_rain.local_coords = false
	_rain.visibility_aabb = AABB(Vector3(-25, -20, -25), Vector3(50, 40, 50))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 0.5, 18)
	pm.direction = Vector3(0.08, -1, 0)
	pm.spread = 1.0
	pm.initial_velocity_min = 20.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3.ZERO
	_rain.process_material = pm
	var q := BoxMesh.new()
	q.size = Vector3(0.012, 0.7, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.7, 0.8, 1.0, 0.3)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	_rain.draw_pass_1 = q
	add_child(_rain)


func _people() -> void:
	person("maren", Vector3(7, 0, -22), 2.4, "the diver", [["", "kw_maren_early"], ["intro_done", "kw_maren"]], {}, "join_maren")
	person("", Vector3(25.5, 0, 2.4), 0.0, "Auntie Fuse", [["", "kw_fuse_1"], ["kilowatt_clear", "kw_fuse_2"], ["undertow_clear", "kw_fuse_3"]], {"kind": "dress", "pose": "work", "coat": "a8324a", "trim": "ffe2a8", "legs": "2a1a2a", "skin": "c98f66", "hair": "e8e4ee", "h": 0.92})
	person("", Vector3(-12, 0, 9), -1.2, "the off-duty guard", [["", "kw_guard_1"], ["join_maren", "kw_guard_2"], ["kilowatt_clear", "kw_guard_3"]], {"kind": "worker", "pose": "phone", "coat": "2a3658", "trim": "19e0ff", "legs": "161a2c", "skin": "e2b590", "hair": "2a2020"})
	person("", Vector3(5.8, 0, 38), 1.3, "the street preacher", [["", "kw_preacher_1"], ["ochre_clear", "kw_preacher_2"]], {"kind": "robe", "pose": "cheer", "coat": "5a4a86", "trim": "ffffff", "legs": "4d4470", "skin": "7a4a30", "hair": "b8b2d0", "h": 1.06})
	person("", Vector3(-10.5, 0, -16), 0.6, "the kid with the drone", [["", "kw_kid_1"], ["kilowatt_clear", "kw_kid_2"]], {"kind": "boy", "pose": "look", "coat": "ffb02e", "trim": "2bff9a", "legs": "2c2748", "skin": "d9a37c", "hair": "26163a"})
	if WorldBridge.flag("intro_done"):
		person("elin", Vector3(-16.5, 0, -21.5), 2.6, "???", [["", "kw_elin_1"], ["kilowatt_clear", "kw_elin_2"]], {}, "join_elin")


func _animate(delta: float) -> void:
	for i in _rings.size():
		_rings[i].rotate_y(delta * (0.4 + 0.25 * i) * (1.0 if i % 2 == 0 else -1.0))
	_train_t += delta
	if _train:
		_train.position.z = 190.0 - fmod(_train_t * 38.0, 420.0)
	var cam := get_viewport().get_camera_3d()
	if _rain and (player or cam):
		_rain.global_position = (player if player else cam).global_position + Vector3.UP * 11.0
