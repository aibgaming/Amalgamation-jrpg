class_name StageSets
extends RefCounted
## The scenery around a battle, one set per city and dungeon. Each has a landmark behind
## the enemies, another behind the party, and a ring in three depths: props, buildings, skyline.
## Nothing stands closer than CLEAR, where the fighters and the camera move.

const CLEAR := 13.0
const DARK := Color("0c0b14")
const PAPER := Color("f2ebde")

var moving: Array[Node3D] = []
var _p: PaperSet
var _rng := RandomNumberGenerator.new()
var _root: Node3D
var _paint := PaperSet.paint()



func build(root: Node3D, id: StringName, haze: Color) -> void:
	_root = root
	_p = PaperSet.new(haze)
	_rng.seed = hash(id)
	call("_" + id)
	_mesh(root)


func _mesh(parent: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _p.mesh()
	mi.material_override = _paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Goes round the ring, leaving out the gaps kept for the two landmarks.
func _around(count: int, near: float, far: float, each: Callable, gap := 0.0) -> void:
	for i in count:
		var a := TAU * (i + 0.5) / count + _rng.randf_range(-0.04, 0.04)
		if absf(angle_difference(a, 0.0)) < gap or absf(angle_difference(a, PI)) < gap:
			continue
		_p.at(a, _rng.randf_range(near, far))
		each.call(i)


## A piece built by `draw` around its own middle, free to turn or float.
## `motion` is how fast it spins, and how far it bobs.
func _loose(angle: float, radius: float, offset: Vector3, draw: Callable, motion: Vector2) -> void:
	var node := Node3D.new()
	node.transform = PaperSet.place(angle, radius) * Transform3D(Basis(), offset)
	_root.add_child(node)
	var kept := _p
	_p = PaperSet.new(kept._haze)
	_p.loose(radius)
	draw.call()
	_mesh(node)
	_p = kept
	node.set_meta(&"motion", motion)
	node.set_meta(&"home", node.position)
	moving.append(node)


func _sign(angle: float, radius: float, pos: Vector3, text: String, px: int, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = UiKit.font()
	l.font_size = px
	l.pixel_size = 0.02
	l.modulate = color
	l.outline_size = 0
	l.transform = PaperSet.place(angle, radius) * Transform3D(Basis(), pos)
	_root.add_child(l)


func _windows(w: float, h: float, z: float, colors: Array, chance: float, step := Vector2(0.9, 1.1), from := 0.8) -> void:
	var cols := floori((w - 0.5) / step.x)
	for r in floori((h - from - 0.4) / step.y):
		for c in cols:
			if _rng.randf() < chance:
				_p.box(Vector3((c - (cols - 1) * 0.5) * step.x, from + r * step.y, z), Vector3(step.x * 0.55, step.y * 0.55, 0.04), colors[_rng.randi() % colors.size()], true)


func _gable(w: float, base: float, rise: float, z: float, color: Color) -> void:
	_p.cut([Vector2(-w * 0.5, base), Vector2(w * 0.5, base), Vector2(0, base + rise)], z, color)


func _arch(x: float, w: float, h: float, z: float, color: Color, glow := false) -> void:
	_p.box(Vector3(x, 0, z), Vector3(w, h - w * 0.5, 0.04), color, glow)
	_p.disc(Vector3(x, h - w * 0.5, z + 0.03), w * 0.5, color, glow, 0.0, PI)


# --- Kilowatt: shopfronts under lit towers, and the Merge crystal at the end of the street ---

func _kilowatt() -> void:
	var neon := [Color("ff2e93"), Color("19d3e6"), Color("ffd400")]
	_around(30, 27.0, 31.0, func(i: int) -> void:
		var w := _rng.randf_range(4.0, 6.5)
		var h := _rng.randf_range(9.0, 19.0)
		_p.box(Vector3.ZERO, Vector3(w, h, 2.0), Color("2a1750"))
		_windows(w, h, 1.03, [Color("ff9a5c"), Color("19b4d3"), Color("c03a9a"), Color("56308f")], 0.42)
		if i % 3 == 0:
			_p.box(Vector3(0, h, 0), Vector3(0.18, 3.0, 0.18), Color("56308f"))
			_p.box(Vector3(0, h + 3.0, 0), Vector3(0.4, 0.4, 0.4), neon[0], true), 0.16)
	_around(18, 19.5, 21.5, func(i: int) -> void:
		var c: Color = neon[i % 3]
		var h := _rng.randf_range(3.8, 5.6)
		_p.box(Vector3.ZERO, Vector3(5.2, h, 1.6), Color("1a1236"))
		_p.box(Vector3(-0.7, 0.35, 0.82), Vector3(3.0, 1.7, 0.04), Color("ff8a3d") if i % 2 else Color("2fc79a"), true)
		for k in 4:
			_p.box(Vector3(-1.9 + k * 0.8, 0.35, 0.86), Vector3(0.28, 0.5 + 0.3 * (k % 3), 0.04), DARK)
		_p.box(Vector3(1.7, 0, 0.82), Vector3(0.95, 2.0, 0.04), DARK)
		for k in 6:
			_p.cut([Vector2(-2.3 + k * 0.56, 2.1), Vector2(-1.74 + k * 0.56, 2.1), Vector2(-1.74 + k * 0.56, 2.65), Vector2(-2.3 + k * 0.56, 2.65)], 1.2, PAPER if k % 2 else c, true)
		_p.box(Vector3(2.9, 1.6, 0.9), Vector3(0.7, 2.6, 0.14), c, true)
		_p.box(Vector3(2.9, 1.75, 1.0), Vector3(0.45, 2.3, 0.06), DARK)
		for k in 3:
			_p.box(Vector3(2.9, 1.95 + k * 0.7, 1.06), Vector3(0.26, 0.4, 0.04), c, true), 0.3)
	_around(12, 14.5, 15.5, func(i: int) -> void:
		if i % 2:
			_p.box(Vector3.ZERO, Vector3(0.14, 4.2, 0.14), DARK)
			_p.bar(Vector3(0, 4.1, 0.1), Vector3(1.1, 4.3, 0.1), 0.12, DARK)
			_p.box(Vector3(1.2, 4.1, 0.1), Vector3(0.7, 0.16, 0.3), neon[1], true)
		else:
			_p.box(Vector3.ZERO, Vector3(1.1, 2.0, 0.8), Color("ffb800"))
			_p.box(Vector3(-0.14, 0.75, 0.42), Vector3(0.62, 0.95, 0.04), DARK)
			for k in 6:
				_p.box(Vector3(-0.3 + 0.17 * (k % 3), 0.85 + 0.42 * (k / 3), 0.46), Vector3(0.1, 0.26, 0.03), neon[k % 3], true), 0.3)
	for a: float in [0.0, PI]:
		_p.at(a, 27.0)
		for k in 4:
			_p.box(Vector3(0, k * 0.5, 0), Vector3(9.0 - k * 1.6, 0.5, 2.0), Color("3a1f6b"))
			_p.box(Vector3(0, k * 0.5 + 0.38, 1.02), Vector3(9.0 - k * 1.6, 0.08, 0.04), neon[k % 2], true)
		_loose(a, 27.0, Vector3(0, 6.6, 0), func() -> void:
			_p.ring(Vector3.ZERO, 3.2, 0.16, Color("ffd400"), true)
			_p.ring(Vector3.ZERO, 3.9, 0.08, neon[0], true, 0.4, 5.4), Vector2(0.25, 0.0))
		_loose(a, 26.5, Vector3(0, 6.6, 0), func() -> void:
			_p.cut([Vector2(-1.3, 0), Vector2(0, -2.3), Vector2(0, 2.3)], 0.0, Color("8ff4ff"), true)
			_p.cut([Vector2(0, -2.3), Vector2(1.3, 0), Vector2(0, 2.3)], 0.0, Color("19b9d3"), true), Vector2(0.0, 0.25))


# --- Substation Zero: server racks, coils, and a barred gate ---

func _substation_zero() -> void:
	var leds := [Color("ff2e93"), Color("19d3e6"), Color("ffd400")]
	_around(26, 27.0, 28.0, func(i: int) -> void:
		_p.box(Vector3.ZERO, Vector3(7.2, 13.0, 1.0), Color("1a1470") if i % 2 else Color("221a86"))
		_p.box(Vector3(0, 0, 0.6), Vector3(7.2, 0.9, 0.3), DARK)
		_p.box(Vector3(-3.3, 0, 0.7), Vector3(0.6, 13.0, 0.5), Color("120e4e"))
		if i % 2:
			for k in 6:
				_p.box(Vector3(0.4, 5.2 + k * 0.5, 0.55), Vector3(3.0, 0.2, 0.08), DARK)
		else:
			_p.box(Vector3(0.4, 7.4, 0.55), Vector3(2.2, 0.16, 0.08), leds[1], true), 0.2)
	_around(20, 20.0, 21.5, func(i: int) -> void:
		if i % 2:
			_p.box(Vector3.ZERO, Vector3(2.0, 1.0, 1.4), Color("15103f"))
			for k in 7:
				_p.box(Vector3(0, 1.0 + k * 0.62, 0), Vector3(1.9 if k % 2 == 0 else 1.1, 0.5, 1.2), Color("4a3bd0") if k % 2 == 0 else Color("2c2390"))
			_p.box(Vector3(0, 5.4, 0), Vector3(0.5, 0.9, 0.5), leds[2], true)
			_p.rope(Vector3(0, 6.1, 0.1), Vector3(6.4, 6.1, 0.1), 1.1, 0.1, DARK)
		else:
			_p.box(Vector3.ZERO, Vector3(3.4, 4.6, 1.2), Color("0f0c30"))
			for r in 9:
				for c in 4:
					if _rng.randf() < 0.62:
						_p.box(Vector3(-1.15 + c * 0.76, 0.5 + r * 0.44, 0.62), Vector3(0.5, 0.14, 0.04), leds[_rng.randi() % 3], true), 0.3)
	_around(14, 14.2, 15.4, func(i: int) -> void:
		if i % 2:
			for k in 5:
				_p.cut([Vector2(-1.5 + k * 0.6, 0.7), Vector2(-1.2 + k * 0.6, 0.7), Vector2(-0.9 + k * 0.6, 1.15), Vector2(-1.2 + k * 0.6, 1.15)], 0.08, Color("ffd400"), true)
			_p.box(Vector3(0, 0.7, 0), Vector3(3.2, 0.45, 0.1), DARK)
			for x: float in [-1.4, 1.4]:
				_p.box(Vector3(x, 0, 0), Vector3(0.14, 0.75, 0.5), DARK)
		else:
			_p.box(Vector3.ZERO, Vector3(1.3, 1.5, 0.9), Color("3a2fb4"))
			_p.box(Vector3(0, 0.9, 0.47), Vector3(0.8, 0.3, 0.04), leds[1], true)
			_p.rope(Vector3(0.6, 1.3, 0.4), Vector3(2.8, 0.05, 0.4), 0.3, 0.09, DARK), 0.3)
	for a: float in [0.0, PI]:
		_p.at(a, 25.5)
		_p.box(Vector3(0, 0, -0.6), Vector3(9.4, 8.4, 0.5), DARK)
		for x: float in [-5.0, 5.0]:
			_p.box(Vector3(x, 0, 0), Vector3(1.2, 9.2, 1.4), Color("3327a8"))
			_p.box(Vector3(x, 1.0, 0.72), Vector3(0.18, 7.0, 0.05), leds[1], true)
		for k in 9:
			_p.box(Vector3(-4.0 + k, 0, 0), Vector3(0.14, 8.0, 0.14), leds[0], true)
		for y: float in [2.2, 5.4]:
			_p.box(Vector3(0, y, 0.1), Vector3(9.0, 0.16, 0.14), leds[0], true)
		_p.box(Vector3(0, 8.4, 0), Vector3(11.4, 1.3, 1.2), Color("3327a8"))
		_sign(a, 25.5, Vector3(0, 9.05, 0.65), "SUBSTATION 0", 52, leds[2])


# --- Windrow: cottages and fences in front of hills, with turning mills ---

func _mill(a: float, r: float, size: float) -> void:
	_p.at(a, r)
	_p.cut([Vector2(-1.2, 0) * size, Vector2(1.2, 0) * size, Vector2(0.8, 7.0) * size, Vector2(-0.8, 7.0) * size], 0.0, PAPER)
	_p.cut([Vector2(0.3, 0) * size, Vector2(1.2, 0) * size, Vector2(0.8, 7.0) * size, Vector2(0.3, 7.0) * size], 0.02, Color("cfd6cf"))
	_p.cut([Vector2(-1.1, 7.0) * size, Vector2(1.1, 7.0) * size, Vector2(0, 8.6) * size], 0.04, Color("d8432f"))
	_p.box(Vector3(0, 0, 0.1), Vector3(0.8, 1.6, 0.1) * size, Color("4a2f26"))
	_p.box(Vector3(0, 3.6 * size, 0.1), Vector3(0.5, 0.7, 0.1) * size, Color("2c5f8f"))
	_loose(a, r, Vector3(0, 7.2 * size, 0.6), func() -> void:
		for k in 4:
			var d := Vector2.from_angle(k * PI * 0.5)
			var n := d.orthogonal()
			_p.bar(Vector3.ZERO, Vector3(d.x, d.y, 0) * 4.6 * size, 0.16 * size, Color("7a5138"))
			_p.cut([d * 1.0 * size, d * 4.5 * size, (d * 4.5 + n * 1.0) * size, (d * 1.0 + n * 0.8) * size], 0.02, Color("fffaf0"))
		_p.disc(Vector3(0, 0, 0.05), 0.3 * size, Color("7a5138")), Vector2(0.5, 0.0))


func _windrow() -> void:
	_around(22, 29.0, 31.0, func(i: int) -> void:
		_p.disc(Vector3(0, -1.5, 0), _rng.randf_range(6.0, 9.5), Color("6fae45") if i % 2 else Color("568f3c"), false, 0.0, PI, 0.62))
	for a: float in [0.42, 0.95, 1.9, 2.7, 3.7, 4.5, 5.3, 5.95]:
		_mill(a, 26.5, _rng.randf_range(0.9, 1.25))
	_around(15, 19.0, 22.0, func(i: int) -> void:
		if i % 4 == 3:
			_p.box(Vector3.ZERO, Vector3(0.6, 2.2, 0.4), Color("6e4630"))
			for k in 4:
				_p.disc(Vector3([-0.9, 0.9, 0.0, 0.1][k], [2.9, 3.0, 4.0, 2.8][k], 0.25 + k * 0.03), [1.3, 1.25, 1.4, 1.1][k], [Color("3f8f35"), Color("347c2f"), Color("57ab40"), Color("469a3a")][k])
			return
		var w := _rng.randf_range(4.0, 5.2)
		_p.box(Vector3.ZERO, Vector3(w, 2.6, 2.0), Color("f7efdd"))
		_p.box(Vector3.ZERO, Vector3(w + 0.1, 0.4, 2.1), Color("8d5a3c"))
		_gable(w + 0.9, 2.6, 2.2, 1.15, [Color("c9402f"), Color("2f5f96"), Color("d9772f")][i % 3])
		_p.disc(Vector3(0, 3.35, 1.2), 0.32, Color("f7efdd"))
		_p.box(Vector3(w * 0.3, 0.1, 1.06), Vector3(0.85, 1.75, 0.06), Color("6e3f2a"))
		for x: float in [-0.32, 0.02]:
			_p.box(Vector3(w * x, 1.05, 1.06), Vector3(0.8, 0.9, 0.06), Color("5a3a2a"))
			_p.box(Vector3(w * x, 1.13, 1.1), Vector3(0.62, 0.74, 0.04), Color("3f79ad"))
			_p.box(Vector3(w * x, 0.9, 1.16), Vector3(0.95, 0.2, 0.2), Color("e8475f")), 0.24)
	_around(26, 14.2, 15.0, func(i: int) -> void:
		if i % 3 != 2:
			for x in 4:
				_p.cut([Vector2(-1.35 + x * 0.85, 0), Vector2(-1.1 + x * 0.85, 0), Vector2(-1.1 + x * 0.85, 1.05), Vector2(-1.225 + x * 0.85, 1.25), Vector2(-1.35 + x * 0.85, 1.05)], 0.06, PAPER)
			for y: float in [0.35, 0.8]:
				_p.box(Vector3(0.05, y, 0), Vector3(3.3, 0.13, 0.06), Color("ddd3bd"))
		for k in 7:
			var x := _rng.randf_range(-1.9, 1.9)
			var h := _rng.randf_range(0.35, 0.8)
			_p.cut([Vector2(x - 0.1, 0), Vector2(x + 0.1, 0), Vector2(x + _rng.randf_range(-0.2, 0.2), h)], 0.25, Color("3d8a33"))
			if k % 3 == 0:
				_p.disc(Vector3(x, h, 0.3), 0.11, [Color("ffd447"), Color("ff6b8a"), Color("ffffff")][i % 3]), 0.2)
	for a: float in [0.0, PI]:
		_p.at(a, 24.0)
		_p.cut([Vector2(-4.4, 0), Vector2(4.4, 0), Vector2(4.4, 4.2), Vector2(2.9, 6.6), Vector2(0, 7.8), Vector2(-2.9, 6.6), Vector2(-4.4, 4.2)], 0.0, Color("b3362a"))
		for k in 3:
			_p.bar(Vector3([-4.8, -3.0, 0.0][k], [4.0, 6.7, 8.0][k], 0.1), Vector3([-3.0, 0.0, 3.0][k], [6.7, 8.0, 6.7][k], 0.1), 0.35, Color("5b2a24"))
		_p.bar(Vector3(3.0, 6.7, 0.1), Vector3(4.8, 4.0, 0.1), 0.35, Color("5b2a24"))
		_p.box(Vector3(0, 0, 0.1), Vector3(3.8, 3.7, 0.1), PAPER)
		_p.box(Vector3(0, 0.2, 0.17), Vector3(3.4, 3.3, 0.1), Color("962a20"))
		for s: float in [-1.0, 1.0]:
			_p.bar(Vector3(-1.7 * s, 0.25, 0.26), Vector3(1.7 * s, 3.45, 0.26), 0.24, PAPER)
		_p.box(Vector3(0, 4.9, 0.1), Vector3(1.3, 1.1, 0.1), PAPER)
		_p.box(Vector3(0, 5.05, 0.17), Vector3(1.0, 0.8, 0.1), Color("40201c"))


# --- Hollow Granary: silos and lanterns inside a great barn ---

func _hollow_granary() -> void:
	_around(30, 27.0, 27.6, func(i: int) -> void:
		for k in 4:
			_p.box(Vector3(-2.2 + k * 1.5, 0, 0), Vector3(1.42, 13.0, 0.5), [Color("7a2f12"), Color("8a3815"), Color("6c2810")][(i + k) % 3])
		_p.box(Vector3(0, 4.6, 0.3), Vector3(6.2, 0.5, 0.3), Color("4b1c0c"))
		if i % 2:
			_p.box(Vector3(0, 6.3, 0.3), Vector3(1.5, 2.2, 0.1), Color("ffcf6b"), true)
			_p.box(Vector3(0, 6.3, 0.4), Vector3(0.14, 2.2, 0.08), Color("4b1c0c")), 0.18)
	_around(12, 21.0, 22.5, func(i: int) -> void:
		var h := _rng.randf_range(6.0, 8.5)
		if i % 2:
			for k in 5:
				_p.box(Vector3(-1.6 + k * 0.8, 0.8, 0), Vector3(0.82, h, 1.2), [Color("d9a441"), Color("f0bd55"), Color("fbd37a"), Color("e3ae4a"), Color("b98430")][k])
			_p.cut([Vector2(-2.2, h + 0.8), Vector2(2.2, h + 0.8), Vector2(0.4, h + 2.6), Vector2(-0.4, h + 2.6)], 0.65, Color("8f4a1e"))
			for y in 3:
				_p.box(Vector3(0, 1.6 + y * h * 0.3, 0.04), Vector3(4.2, 0.18, 1.3), Color("9c6a25"))
			for x: float in [-1.5, 1.5]:
				_p.box(Vector3(x, 0, 0), Vector3(0.3, 0.9, 1.0), Color("4b1c0c"))
		else:
			_p.box(Vector3.ZERO, Vector3(0.7, 12.0, 0.7), Color("5c260f"))
			for s: float in [-1.0, 1.0]:
				_p.bar(Vector3(0, 6.0, 0.3), Vector3(s * 2.6, 9.0, 0.3), 0.4, Color("5c260f"))
			_p.box(Vector3(0, 9.0, 0), Vector3(6.4, 0.6, 0.6), Color("5c260f"))
			for s: float in [-2.4, 2.4]:
				_p.box(Vector3(s, 6.9, 0.3), Vector3(0.06, 2.1, 0.06), DARK)
				_p.disc(Vector3(s, 6.5, 0.35), 0.48, Color("ffd24a"), true)
				_p.box(Vector3(s, 6.85, 0.4), Vector3(0.6, 0.16, 0.1), DARK), 0.28)
	_around(18, 14.4, 16.0, func(i: int) -> void:
		if i % 3 == 0:
			_p.box(Vector3.ZERO, Vector3(2.2, 1.1, 1.3), Color("e0a234"))
			_p.box(Vector3(0.2, 1.1, 0), Vector3(1.7, 0.9, 1.1), Color("eeb44a"))
			for x: float in [-0.55, 0.55]:
				_p.box(Vector3(x, 0, 0.02), Vector3(0.1, 1.12, 1.34), Color("8f4a1e"))
		elif i % 3 == 1:
			_p.disc(Vector3(0, 0, 0), 1.9, Color("f2b53c"), false, 0.0, PI, 0.72)
			_p.disc(Vector3(0.5, 0, 0.05), 1.2, Color("ffcf62"), false, 0.0, PI, 0.7)
		else:
			for x: float in [-0.55, 0.45]:
				_p.disc(Vector3(x, 0.55, 0.2), 0.62, Color("d8b27c"), false, 0.0, TAU, 0.95)
				_p.cut([Vector2(x - 0.15, 1.0), Vector2(x + 0.15, 1.0), Vector2(x + 0.3, 1.4), Vector2(x - 0.3, 1.4)], 0.22, Color("b98b55")), 0.26)
	for a: float in [0.0, PI]:
		_p.at(a, 25.0)
		_p.box(Vector3.ZERO, Vector3(10.0, 9.4, 0.3), Color("4b1c0c"))
		for s: float in [-1.0, 1.0]:
			_p.box(Vector3(s * 2.35, 0, 0.2), Vector3(4.4, 8.6, 0.2), Color("a8451b"))
			for k in 2:
				var y := 0.3 + k * 4.2
				_p.bar(Vector3(s * 0.4, y, 0.36), Vector3(s * 4.3, y + 3.8, 0.36), 0.45, Color("e8b25c"))
				_p.box(Vector3(s * 2.35, y + 3.75, 0.3), Vector3(4.4, 0.45, 0.14), Color("e8b25c"))
			_p.box(Vector3(s * 4.45, 0, 0.3), Vector3(0.4, 8.6, 0.16), Color("e8b25c"))
		_p.box(Vector3(0, 0, 0.36), Vector3(0.16, 8.6, 0.1), Color("ffcf6b"), true)


# --- Ochre: arches, domes and strung banners round a glass dial ---

func _ochre() -> void:
	_around(24, 28.0, 30.5, func(i: int) -> void:
		var h := _rng.randf_range(6.0, 12.0)
		var w := _rng.randf_range(3.6, 5.6)
		var c: Color = [Color("c75a2b"), Color("a84426"), Color("dd7a36")][i % 3]
		_p.box(Vector3.ZERO, Vector3(w, h, 2.0), c)
		if i % 2:
			_p.disc(Vector3(0, h, 0.6), w * 0.42, Color("3a2f8f"), false, 0.0, PI, 1.15)
			_p.box(Vector3(0, h + w * 0.46, 0.6), Vector3(0.12, 1.3, 0.1), Color("ffd58a"))
		else:
			for k in 4:
				_p.box(Vector3(w * (-0.38 + 0.253 * k), h, 0.7), Vector3(w * 0.14, 0.7, 0.5), c)
		_windows(w, h, 1.05, [Color("3a1f5c"), Color("ffd58a")], 0.45, Vector2(1.2, 1.7), 2.0), 0.18)
	_around(16, 20.0, 22.0, func(i: int) -> void:
		var h := _rng.randf_range(4.2, 5.8)
		_p.box(Vector3.ZERO, Vector3(6.0, h, 1.8), Color("f0954a") if i % 2 else Color("e37f38"))
		_p.box(Vector3.ZERO, Vector3(6.1, 0.7, 1.9), Color("8f3d22"))
		_p.box(Vector3(0, h, 0), Vector3(6.3, 0.35, 2.0), Color("ffc47a"))
		_arch(-1.9, 1.2, 2.6, 0.97, Color("ffd9a0"))
		_arch(-1.9, 0.95, 2.4, 1.02, Color("2b2070"))
		for x: float in [0.1, 1.9]:
			_arch(x, 1.0, 2.0, 0.97, Color("5c2138"))
		_p.cut([Vector2(-0.8, 2.9), Vector2(2.9, 2.9), Vector2(2.6, 2.3), Vector2(-1.1, 2.3)], 1.5, Color("34309a") if i % 2 else Color("d23f4f"))
		_p.rope(Vector3(-3.0, h + 0.3, 2.4), Vector3(4.6, h + 0.5, 2.4), 1.0, 0.5, [Color("34309a"), Color("f6e3c0"), Color("d23f4f")][i % 3]), 0.28)
	_around(16, 14.3, 15.8, func(i: int) -> void:
		if i % 3 == 0:
			_p.bar(Vector3(0, 0, 0), Vector3(0.5, 4.0, 0), 0.34, Color("8a4a2a"))
			for k in 7:
				var d := Vector2.from_angle(0.1 + k * 0.5)
				_p.cut([Vector2(0.5, 4.0), Vector2(0.5, 4.0) + d * 1.1 + Vector2(0, 0.35), Vector2(0.5, 4.0) + d * 2.0 - Vector2(0, 0.45)], 0.05 + k * 0.02, Color("2f8f5b") if k % 2 else Color("3fae6a"))
		else:
			for k in 3:
				var x := -0.9 + k * 0.85
				var s: float = [0.55, 0.75, 0.45][k]
				_p.disc(Vector3(x, s * 0.9, 0.1 * k), s * 0.72, [Color("c4552c"), Color("34309a"), Color("f0b05a")][(i + k) % 3], false, 0.0, TAU, 1.25)
				_p.box(Vector3(x, s * 1.7, 0.1 * k), Vector3(s * 0.7, s * 0.3, 0.1), Color("7a2f22")), 0.26)
	for a: float in [0.0, PI]:
		_p.at(a, 26.0)
		_p.box(Vector3.ZERO, Vector3(10.0, 2.0, 2.0), Color("e88a3f"))
		_p.box(Vector3(0, 2.0, 0), Vector3(7.4, 0.6, 1.8), Color("ffc47a"))
		_loose(a, 25.5, Vector3(0, 7.2, 0), func() -> void:
			var glass := [Color("ff4f5e"), Color("ffd58a"), Color("4f7fe0"), Color("8fe0d0")]
			for k in 12:
				var from := TAU * k / 12.0
				_p.cut([Vector2.ZERO, Vector2.from_angle(from) * 4.0, Vector2.from_angle(from + TAU / 24.0) * 4.1, Vector2.from_angle(from + TAU / 12.0) * 4.0], 0.0, glass[k % 4], true)
				_p.bar(Vector3(0, 0, 0.04), Vector3(cos(from), sin(from), 0.0) * 4.1 + Vector3(0, 0, 0.04), 0.12, Color("3a1f3c"))
			_p.ring(Vector3(0, 0, 0.06), 4.0, 0.4, Color("3a1f3c"))
			_p.disc(Vector3(0, 0, 0.08), 0.8, Color("fff3d0"), true), Vector2(0.08, 0.0))


# --- Annealing Works: furnaces, stacks and leaning panes of glass ---

func _annealing_works() -> void:
	_around(26, 27.5, 28.5, func(i: int) -> void:
		_p.box(Vector3.ZERO, Vector3(7.2, _rng.randf_range(8.0, 12.0), 1.0), Color("8f1418") if i % 2 else Color("74101a"))
		_p.box(Vector3(0, 3.6, 0.6), Vector3(7.4, 0.45, 0.4), Color("4a0c18"))
		_p.box(Vector3(0, 5.0, 0.6), Vector3(7.4, 0.25, 0.4), Color("c2452a"))
		if i % 3 == 0:
			_p.cut([Vector2(-1.3, 8.0), Vector2(1.3, 8.0), Vector2(0.9, 17.0), Vector2(-0.9, 17.0)], 0.7, Color("52101c"))
			for k in 2:
				_p.box(Vector3(0, 14.4 + k * 1.2, 0.75), Vector3(2.0, 0.5, 0.1), Color("ff9a3d"), true), 0.2)
	_around(14, 20.0, 21.5, func(i: int) -> void:
		if i % 2:
			_p.box(Vector3.ZERO, Vector3(4.6, 4.4, 2.0), Color("5a1220"))
			_p.cut([Vector2(-2.3, 4.4), Vector2(2.3, 4.4), Vector2(0.9, 6.2), Vector2(-0.9, 6.2)], 0.95, Color("451020"))
			_p.box(Vector3(0, 6.2, 0), Vector3(1.5, 5.5, 1.2), Color("5a1220"))
			_arch(0.0, 2.9, 3.1, 1.06, Color("2c0810"))
			_arch(0.0, 2.4, 2.7, 1.12, Color("ff7a1f"), true)
			_arch(0.0, 1.6, 1.9, 1.18, Color("ffc93f"), true)
			_arch(0.0, 0.8, 1.1, 1.24, Color("fff3b0"), true)
			for x in 5:
				_p.box(Vector3(-1.1 + x * 0.55, 0, 1.34), Vector3(0.1, 2.4, 0.06), Color("2c0810"))
		else:
			_p.box(Vector3.ZERO, Vector3(5.0, 0.5, 1.2), Color("3a0d18"))
			for k in 4:
				_p.box(Vector3(-1.8 + k * 1.2, 0.5, 0), Vector3(0.9, _rng.randf_range(2.0, 4.2), 0.9), Color("b5302a") if k % 2 else Color("d9562f"))
				_p.disc(Vector3(-1.8 + k * 1.2, 1.5, 0.5), 0.3, Color("ffd58a"), true), 0.26)
	_around(16, 14.3, 15.6, func(i: int) -> void:
		if i % 4 == 3:
			_p.box(Vector3.ZERO, Vector3(1.5, 0.9, 1.0), Color("3a0d18"))
			_p.disc(Vector3(0, 0.9, 0.4), 0.62, Color("ff9a3d"), true, 0.0, PI, 0.8)
			return
		var glass := [Color("7a6fd8"), Color("f0577a"), Color("7fc4a8"), Color("f2b84a")]
		var s := _rng.randf_range(0.8, 1.15)
		for k in 4:
			var x := (-1.4 + k * 0.72) * s
			_p.cut([Vector2(x, 0), Vector2(x + 0.68 * s, 0), Vector2(x + 1.3 * s, 2.7 * s), Vector2(x + 0.62 * s, 2.7 * s)], 0.0, glass[(k + i) % 4], true)
		_p.bar(Vector3(-1.45 * s, 0, 0.03), Vector3(-0.8 * s, 2.75 * s, 0.03), 0.12, Color("3a0d18"))
		_p.box(Vector3(0, 0, 0.02), Vector3(3.0 * s, 0.14, 0.2), Color("3a0d18")), 0.26)
	for a: float in [0.0, PI]:
		_p.at(a, 25.0)
		for s: float in [-1.0, 1.0]:
			_p.box(Vector3(s * 4.9, 0, 0), Vector3(1.1, 9.6, 1.2), Color("3a0d18"))
		_p.box(Vector3(0, 9.4, 0), Vector3(11.4, 1.0, 1.2), Color("3a0d18"))
		_p.bar(Vector3(-2.9, 9.5, 0.2), Vector3(-2.9, 6.6, 0.2), 0.22, Color("c2452a"))
		_p.bar(Vector3(2.9, 9.5, 0.2), Vector3(2.9, 6.6, 0.2), 0.22, Color("c2452a"))
		_p.cut([Vector2(-3.5, 6.8), Vector2(-2.3, 3.2), Vector2(2.3, 3.2), Vector2(3.5, 6.8)], 0.3, Color("e0653a"))
		_p.cut([Vector2(0.6, 6.8), Vector2(0.6, 3.2), Vector2(2.3, 3.2), Vector2(3.5, 6.8)], 0.33, Color("a93a2c"))
		_p.box(Vector3(0, 6.5, 0.35), Vector3(7.4, 0.5, 0.2), Color("ffb23d"), true)
		_p.box(Vector3(-0.6, 0, 0.4), Vector3(0.9, 6.6, 0.1), Color("ff8a24"), true)
		_p.box(Vector3(-0.6, 0, 0.5), Vector3(0.4, 6.6, 0.1), Color("fff0a0"), true)
		_p.disc(Vector3(-0.6, 0, 0.6), 2.6, Color("ff8a24"), true, 0.0, PI, 0.35)
		_p.disc(Vector3(-0.6, 0, 0.7), 1.5, Color("ffe27a"), true, 0.0, PI, 0.35)


# --- Undertow: houses on stilts, boats, and the terminal's dome over the water ---

func _undertow() -> void:
	_around(26, 29.0, 30.0, func(i: int) -> void:
		_p.box(Vector3(0, -0.2, 0), Vector3(8.0, 0.9, 0.2), Color("1f9fc0") if i % 2 else Color("2fb4cf"))
		if i % 3 == 0:
			_p.cut([Vector2(-5.0, 0.6), Vector2(4.4, 0.6), Vector2(5.4, 3.0), Vector2(-5.4, 3.0)], 0.4, PAPER)
			_p.cut([Vector2(-5.1, 1.0), Vector2(4.6, 1.0), Vector2(4.8, 1.6), Vector2(-5.2, 1.6)], 0.45, Color("e8553f"))
			_p.box(Vector3(-0.8, 3.0, 0.3), Vector3(6.0, 1.5, 0.2), Color("ffffff"))
			for k in 5:
				_p.box(Vector3(-3.0 + k * 1.1, 3.5, 0.45), Vector3(0.5, 0.5, 0.05), Color("2c6f96"))
			for x: float in [-2.0, 0.6]:
				_p.box(Vector3(x, 4.5, 0.3), Vector3(0.9, 2.2, 0.3), Color("ef6a4a"))
				_p.box(Vector3(x, 6.1, 0.35), Vector3(0.95, 0.4, 0.3), Color("23405c")), 0.2)
	_around(15, 20.5, 22.5, func(i: int) -> void:
		for x: float in [-1.7, 1.7]:
			_p.box(Vector3(x, 0, 0.5), Vector3(0.24, 1.3, 0.24), Color("6b3a24"))
			_p.box(Vector3(x * 0.5, 0, -0.5), Vector3(0.2, 1.3, 0.2), Color("54301f"))
		_p.box(Vector3(0, 1.2, 0), Vector3(5.0, 0.28, 2.6), Color("a85a33"))
		_p.box(Vector3(0, 1.48, -0.2), Vector3(3.8, 2.3, 1.6), [Color("2fa7a0"), Color("f2d9b8"), Color("4f86b8")][i % 3])
		_gable(4.7, 3.78, 1.9, 0.75, [Color("e8553f"), Color("1f7f8c"), Color("23405c")][i % 3])
		_p.box(Vector3(-0.9, 1.5, 0.64), Vector3(0.8, 1.6, 0.05), Color("3b2a33"))
		_p.box(Vector3(0.8, 2.1, 0.64), Vector3(1.0, 0.9, 0.05), PAPER)
		_p.box(Vector3(0.8, 2.2, 0.68), Vector3(0.8, 0.7, 0.05), Color("ffd58a"), true)
		if i % 2:
			_p.ring(Vector3(0, 4.5, 0.8), 0.28, 0.2, PAPER), 0.26)
	_around(20, 14.2, 15.0, func(i: int) -> void:
		for x: float in [-1.9, 1.9]:
			_p.box(Vector3(x, 0, 0), Vector3(0.24, 1.3, 0.24), PAPER)
			_p.box(Vector3(x, 1.3, 0), Vector3(0.32, 0.14, 0.32), Color("e8553f"))
		_p.rope(Vector3(-1.9, 1.1, 0.1), Vector3(1.9, 1.1, 0.1), 0.35, 0.1, Color("e8553f"))
		if i % 4 == 1:
			_p.ring(Vector3(-1.9, 0.75, 0.2), 0.26, 0.2, Color("e8553f"))
		elif i % 4 == 3:
			_p.disc(Vector3(0.4, 0.3, -0.5), 0.75, Color("ef6a4a"), false, 0.0, PI)
			_p.box(Vector3(0.4, 0.3, -0.45), Vector3(0.12, 1.6, 0.05), DARK)
			_p.disc(Vector3(0.4, 1.9, -0.42), 0.2, Color("ffd400"), true), 0.2)
	for a: float in [0.0, PI]:
		_p.at(a, 26.0)
		_p.box(Vector3.ZERO, Vector3(13.0, 1.0, 2.0), Color("c9d6d8"))
		_p.box(Vector3(0, 1.0, -0.4), Vector3(12.0, 4.2, 1.4), Color("eef4f2"))
		for k in 7:
			_p.box(Vector3(-5.1 + k * 1.7, 1.0, 0.5), Vector3(0.5, 3.9, 0.4), Color("ffffff"))
			if k < 6:
				_p.box(Vector3(-4.25 + k * 1.7, 1.2, 0.34), Vector3(0.8, 2.7, 0.06), Color("2c6f96"))
		_p.box(Vector3(0, 4.9, 0), Vector3(12.6, 0.8, 1.8), Color("dfe9e8"))
		_sign(a, 26.0, Vector3(0, 5.3, 0.95), "FERRY TERMINAL", 40, Color("23405c"))
		_p.disc(Vector3(0, 5.7, 0.2), 3.4, Color("2f7f86"), false, 0.0, PI, 0.95)
		_p.disc(Vector3(1.0, 5.7, 0.26), 2.0, Color("3f9a9c"), false, 0.0, PI, 1.5)
		_p.box(Vector3(0, 8.8, 0.2), Vector3(0.2, 1.8, 0.2), Color("ffd400"))


# --- Drowned Terminal: ticket gates, benches and boards for ferries that never leave ---

func _board(w: float, rows: int, y: float, z: float) -> void:
	_p.box(Vector3(0, y, z), Vector3(w, rows * 0.55 + 0.5, 0.2), DARK)
	_p.box(Vector3(0, y + rows * 0.55 + 0.42, z + 0.04), Vector3(w, 0.1, 0.2), Color("ff7f6b"), true)
	for r in rows:
		var late := _rng.randf() < 0.35
		var x := -w * 0.5 + 0.35
		for share: float in [0.14, _rng.randf_range(0.28, 0.42), 0.12]:
			var long := share * (w - 0.7)
			_p.box(Vector3(x + long * 0.5, y + 0.28 + r * 0.55, z + 0.13), Vector3(long, 0.24, 0.03), Color("ffc94a"), true)
			x += long + w * 0.05
		_p.box(Vector3(w * 0.5 - 0.5, y + 0.28 + r * 0.55, z + 0.13), Vector3(0.5, 0.24, 0.03), Color("ff4f4f") if late else Color("4fe0b0"), true)


func _drowned_terminal() -> void:
	_around(26, 27.5, 28.5, func(i: int) -> void:
		_p.box(Vector3.ZERO, Vector3(7.2, 13.0, 1.0), Color("0e4654") if i % 2 else Color("0b3b4a"))
		_p.box(Vector3(0, 0, 0.6), Vector3(7.2, 1.0, 0.3), Color("06222c"))
		_arch(0.0, 4.2, 8.2, 0.56, Color("d9684f"))
		_arch(0.0, 3.7, 7.9, 0.62, Color("1f93a6"), true)
		# The sea stands halfway up every window.
		_p.box(Vector3(0, 0, 0.7), Vector3(3.7, 3.4 + 0.5 * (i % 2), 0.05), Color("0f6a80"), true)
		_p.box(Vector3(0, 0, 0.78), Vector3(0.18, 7.8, 0.06), Color("d9684f"))
		_p.box(Vector3(0, 5.4, 0.78), Vector3(3.8, 0.18, 0.06), Color("d9684f")), 0.22)
	_around(16, 20.0, 21.5, func(i: int) -> void:
		if i % 2:
			_p.box(Vector3.ZERO, Vector3(1.5, 12.0, 1.5), Color("176373"))
			_p.box(Vector3.ZERO, Vector3(1.9, 1.1, 1.9), Color("0a2f3b"))
			_p.box(Vector3(0, 1.1, 0), Vector3(1.6, 0.9, 1.6), Color("2fb9a8"))
			_p.box(Vector3(0, 7.6, 0), Vector3(2.1, 0.4, 2.1), Color("d9684f"))
			_p.disc(Vector3(0, 6.1, 0.85), 0.62, PAPER, true)
			_p.bar(Vector3(0, 6.1, 0.9), Vector3(0.1, 6.55, 0.9), 0.08, DARK)
			_p.bar(Vector3(0, 6.1, 0.9), Vector3(0.32, 5.95, 0.9), 0.08, DARK)
		else:
			for x: float in [-1.9, 1.9]:
				_p.box(Vector3(x, 5.6, 0), Vector3(0.1, 6.0, 0.1), DARK)
			_board(5.2, 3, 3.9, 0.0)
			_p.box(Vector3(0, 0.55, 0.4), Vector3(4.4, 0.16, 0.9), Color("e0704f"))
			_p.box(Vector3(0, 0.95, 0.0), Vector3(4.4, 0.5, 0.12), Color("e0704f"))
			for x: float in [-1.8, 0.0, 1.8]:
				_p.box(Vector3(x, 0, 0.3), Vector3(0.14, 0.6, 0.7), DARK), 0.3)
	_around(26, 14.2, 14.6, func(i: int) -> void:
		if i % 5 == 4:
			_p.disc(Vector3(0, 0.02, 0), 1.0, Color("ff6b4f"), false, 0.0, PI, 1.1)
			_p.box(Vector3(0, 0.4, 0.06), Vector3(1.9, 0.28, 0.05), PAPER)
			return
		_p.box(Vector3(-0.9, 0, 0), Vector3(0.5, 1.15, 1.5), Color("1d7f8c"))
		_p.box(Vector3(-0.9, 1.15, 0), Vector3(0.56, 0.1, 1.56), Color("bfe8e0"))
		_p.box(Vector3(-0.9, 0.72, 0.77), Vector3(0.24, 0.24, 0.04), Color("ff4f4f") if i % 3 else Color("4fe0b0"), true)
		for y: float in [0.5, 0.85]:
			_p.box(Vector3(0.1, y, 0.1), Vector3(1.5, 0.09, 0.09), Color("bfe8e0")), 0.16)
	for a: float in [0.0, PI]:
		_p.at(a, 25.0)
		for s: float in [-1.0, 1.0]:
			_p.box(Vector3(s * 5.6, 0, 0), Vector3(1.4, 11.0, 1.6), Color("176373"))
			_p.box(Vector3(s * 5.6, 1.4, 0.84), Vector3(0.2, 7.4, 0.05), Color("4fe0b0"), true)
		_p.box(Vector3(0, 0, -0.5), Vector3(10.0, 9.0, 0.2), Color("06222c"))
		# The last ferry's bow, waiting in the dock.
		_p.cut([Vector2(0, 0), Vector2(3.4, 1.0), Vector2(4.3, 4.6), Vector2(0, 4.6)], -0.2, Color("24505e"))
		_p.cut([Vector2(0, 0), Vector2(-3.4, 1.0), Vector2(-4.3, 4.6), Vector2(0, 4.6)], -0.2, Color("35707e"))
		_p.box(Vector3(0, 4.5, -0.1), Vector3(8.8, 0.3, 0.1), Color("ff7f6b"))
		for s: float in [-1.6, 1.6]:
			_p.disc(Vector3(s, 3.3, -0.05), 0.42, Color("fff2b0"), true)
		_board(9.0, 4, 6.0, 0.4)
		_sign(a, 25.0, Vector3(0, 9.55, 0.9), "DEPARTURES", 64, PAPER)


# --- The Seam: crystals, torn pieces of every city, and the door between ---

func _seam() -> void:
	_around(30, 27.0, 30.5, func(i: int) -> void:
		_p.spike(Vector3.ZERO, _rng.randf_range(2.6, 4.4), _rng.randf_range(8.0, 17.0), [Color("6a4fe0"), Color("8f74f2"), Color("5038c0")][i % 3], _rng.randf_range(-1.6, 1.6)), 0.2)
	_around(22, 19.5, 22.0, func(i: int) -> void:
		for k in 3:
			_p.spike(Vector3(-1.2 + k * 1.1, 0, -0.3 * k), _rng.randf_range(1.0, 1.9), _rng.randf_range(2.0, 5.4), [Color("7d5cff"), Color("a58cff"), Color("5d45d6")][(i + k) % 3], _rng.randf_range(-0.9, 0.9)), 0.26)
	_around(22, 14.3, 15.6, func(i: int) -> void:
		for k in 3:
			_p.spike(Vector3(-0.8 + k * 0.75, 0, 0), _rng.randf_range(0.6, 1.1), _rng.randf_range(0.6, 1.7), Color("c9b8ff") if (i + k) % 3 == 0 else Color("7358e6"), _rng.randf_range(-0.4, 0.4)), 0.24)
	# A tower, a mill, a dome and a mast, each torn off with the rock it stood on.
	for i in 8:
		_loose([0.55, 1.0, 1.5, 2.3, 2.75, 3.75, 4.75, 5.75][i], _rng.randf_range(22.0, 25.0),
			Vector3(0, _rng.randf_range(6.5, 10.0), 0), _torn_piece.bind(i % 4), Vector2(0.0, 0.35))
	for a: float in [0.0, PI]:
		_p.at(a, 25.0)
		for s: float in [-1.0, 1.0]:
			_p.spike(Vector3(s * 5.0, 0, 0), 2.6, 13.0, Color("7d5cff"), -s * 1.6)
			_p.spike(Vector3(s * 7.2, 0, -0.5), 2.4, 8.5, Color("5038c0"), s * 0.8)
		_p.box(Vector3(0, 0, 0.1), Vector3(6.0, 9.2, 0.3), Color("3d2a9c"))
		_p.box(Vector3(0, 0, 0.3), Vector3(5.2, 8.7, 0.1), Color("a98bff"), true)
		for k in 6:
			_p.box(Vector3(-2.2 + k * 0.88, 0, 0.42), Vector3(0.14, 8.7, 0.08), Color("5d45d6"))
		for y: float in [2.4, 5.6]:
			_p.box(Vector3(0, y, 0.44), Vector3(5.2, 0.16, 0.08), Color("5d45d6"))
		_p.cut([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0.35, 4.2), Vector2(0.05, 8.7), Vector2(-0.25, 4.2)], 0.56, Color("ff2e93"), true)


func _torn_piece(kind: int) -> void:
	_p.cut([Vector2(-2.2, 0), Vector2(2.2, 0), Vector2(0.9, -1.5), Vector2(-0.3, -2.6), Vector2(-1.4, -1.2)], 0.0, Color("5d45d6"))
	_p.cut([Vector2(-2.2, 0), Vector2(-0.3, 0), Vector2(-0.3, -2.6), Vector2(-1.4, -1.2)], 0.03, Color("7d63ea"))
	var c: Color = [Color("3a2478"), PAPER, Color("f0954a"), Color("2fa7a0")][kind]
	match kind:
		0:
			_p.box(Vector3.ZERO, Vector3(1.8, 4.2, 0.8), c)
			_windows(1.8, 4.2, 0.43, [Color("ff2e93"), Color("19d3e6"), Color("ffd400")], 0.6, Vector2(0.55, 0.7), 0.4)
		1:
			_p.cut([Vector2(-0.8, 0), Vector2(0.8, 0), Vector2(0.5, 3.2), Vector2(-0.5, 3.2)], 0.1, c)
			_p.cut([Vector2(-0.7, 3.2), Vector2(0.7, 3.2), Vector2(0, 4.2)], 0.12, Color("d8432f"))
			for k in 4:
				var d := Vector2.from_angle(0.5 + k * PI * 0.5) * 1.9
				_p.bar(Vector3(0, 3.2, 0.3), Vector3(d.x, 3.2 + d.y, 0.3), 0.34, Color("ffffff"))
		2:
			_p.box(Vector3.ZERO, Vector3(2.6, 1.9, 0.8), c)
			_arch(0.0, 0.9, 1.4, 0.44, Color("2b2070"))
			_p.disc(Vector3(0, 1.9, 0.3), 1.1, Color("3a2f8f"), false, 0.0, PI)
		3:
			_p.cut([Vector2(-1.5, 0.1), Vector2(1.4, 0.1), Vector2(1.9, 1.1), Vector2(-1.8, 1.1)], 0.2, c)
			_p.box(Vector3(0, 1.1, 0.2), Vector3(0.14, 3.0, 0.1), Color("6b3a24"))
			_p.cut([Vector2(0.15, 1.5), Vector2(1.6, 1.5), Vector2(0.15, 3.9)], 0.24, Color("ff7f6b"))
