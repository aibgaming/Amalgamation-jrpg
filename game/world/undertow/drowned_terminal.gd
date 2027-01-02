extends DungeonBase
## Undertow dungeon: a ferry terminal under the waterline, still announcing departures.

const SLATE := Color("0e2c36")
const CORAL := Color("e8806c")

var _ferry: Node3D
var _time := 0.0


func _init() -> void:
	place = &"drowned_terminal"
	plan = [
		"   ooooooo      ",
		"   ooooooo      ",
		"   oooOooo      ",
		"   ooooooo      ",
		"      B         ",
		"     .R.        ",
		"      G    T..  ",
		"  .........3p.  ",
		"  .p.   .  ...  ",
		"  .2.   .   .   ",
		"  L.T   ..1...  ",
		"        .   .   ",
		"   .4..g.  .l.  ",
		"   p.T  .  .2.  ",
		"   ...  .  p..  ",
		"        S       ",
	]
	groups = {"1": ["undertow_pike", "undertow_pike", "undertow_flicker"], "2": ["undertow_warden", "undertow_mauler"], "3": ["undertow_hound", "undertow_hound", "undertow_flicker"], "4": ["undertow_mauler", "undertow_stray"]}
	loot = [[&"anchor_axe", 1], [&"hi_ether", 2], [&"party_potion", 2]]
	bosses = {"B": {"id": &"last_ferry", "flag": "undertow_clear", "pre": "ut_boss_pre", "post": "ut_boss_post"}}
	clear_flag = "undertow_clear"
	if not WorldBridge.flag("undertow_clear"):
		auto_scenes = [["", "elin_aboard", "ut_elin_join"]]
		cast = {"ut_elin_join": "elin"}
	next_chapter = 5
	wall_color = Color("6a8a90")
	shade_color = Color("12303a")
	beam_color = Color("1f4450")
	trim_color = Color("ff9a86")
	light_a = Color("4af0e0")
	light_b = Color("ff8a76")


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("02141f"), "mid": Color("063a4a"), "horizon": Color("0c6a72"), "stars": 0.0, "disc_size": 0.1, "disc_dir": Vector3(0.1, 1.0, -0.4), "disc_color": Color("7ae8e0"), "cloud_amount": 0.25, "cloud_color": Color("0e5a66")},
		"ambient": Color("a8c0c4"), "ambient_energy": 0.9, "sun": Color("d8fff8"), "sun_energy": 1.0, "sun_dir": Vector3(-0.2, 1.0, 0.3),
		"fog": Color("1c5a68"), "fog_begin": 10.0, "fog_end": 58.0, "fog_amount": 0.95, "saturation": 1.0, "glow": 0.6, "glow_threshold": 0.9,
	}


func _build() -> void:
	kit.add_material("ground", "ground", {"color_a": Color("4a6166"), "color_b": Color("566e72"), "tile": 1.5, "line": 0.04, "wet": 0.45, "puddle_a": Color("4af0e0"), "puddle_b": Color("2a8aff")})
	super()
	motes(60, Color("c8fff4"), Vector2(0.05, 0.05), Vector3(0, 0.8, 0), 6.0, 1.5)
	# the roof leaks: drops, and the rings they make on the floor
	var drops := motes(46, Color("d0fff8"), Vector2(0.02, 0.5), Vector3.DOWN * 9.0, 0.75, 6.6, 0.1)
	var fall: ParticleProcessMaterial = drops.process_material
	fall.turbulence_enabled = false
	fall.spread = 0.0
	var rings := motes(46, Color.WHITE, Vector2.ONE, Vector3.UP * 0.001, 0.9, 0.05, 0.0)
	var flat: ParticleProcessMaterial = rings.process_material
	flat.turbulence_enabled = false
	flat.spread = 0.0
	flat.scale_min = 0.6
	flat.scale_max = 1.3
	flat.color_ramp = _ramp()
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.1))
	grow.add_point(Vector2(1, 1))
	var tex := CurveTexture.new()
	tex.curve = grow
	flat.scale_curve = tex
	var q: QuadMesh = rings.draw_pass_1
	q.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/ring.gdshader")
	q.material = m


func _ramp() -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 1.0, 0.97, 0.7))
	g.set_color(1, Color(0.85, 1.0, 0.97, 0.0))
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func _prop(at: Vector3) -> void:
	# waiting-room benches with coral on them
	for z: float in [-0.9, 0.9]:
		kit.box("toon", at + Vector3(0, 0, z), Vector3(3.2, 0.5, 0.9), Color("ff9a86"), 0, true)
		kit.box("toon", at + Vector3(0, 0.5, z * 0.55), Vector3(3.2, 0.7, 0.14), Color("e07a6a"))
	for i in 5:
		var p := at + Vector3(-1.2 + i * 0.6, 0.5, 0.0)
		kit.beam("toon", p, p + Vector3(kit.rng.randf_range(-0.4, 0.4), kit.rng.randf_range(0.7, 1.7), kit.rng.randf_range(-0.3, 0.3)), 0.16, [Color("ff5a7a"), Color("ffc04a"), Color("c87aff")][i % 3])


func _wall_decor(at: Vector3, n: Vector3, i: int) -> void:
	var side := Vector3.UP.cross(n)
	var yaw := atan2(n.x, n.z)
	match i % 6:
		0, 3:
			_window(at, n, side, 1.5 + 0.35 * (i % 4))
		1:
			_board(at, n, side, yaw, i)
		2:
			# a pillar clock, stopped with the others
			kit.box("toon", at + n * 0.5, Vector3(1.3, 6.8, 1.0), Color("7e9ea2"), yaw, true)
			kit.box("toon", at + n * 0.5, Vector3(1.7, 0.9, 1.4), SLATE, yaw)
			kit.box("toon", at + n * 0.5 + Vector3.UP * 4.3, Vector3(1.7, 0.3, 1.4), CORAL, yaw)
			var face := at + n * 1.04 + Vector3.UP * 3.3
			_disc(face, side, 0.58, SLATE)
			_disc(face + n * 0.02, side, 0.5, Color("f4f0e0"))
			kit.beam("toon", face + n * 0.04, face + n * 0.04 + side * 0.16 + Vector3.UP * 0.2, 0.06, SLATE)
			kit.beam("toon", face + n * 0.04, face + n * 0.04 + side * 0.12 - Vector3.UP * 0.34, 0.05, SLATE)
			_weed(at + n * 0.7 - side * 1.5, 4)
			_weed(at + n * 0.5 + side * 1.6, 3)
		4:
			# ticket gates, still asking
			for j in 3:
				var g := at + side * (j * 1.5 - 1.5) + n * 0.8
				kit.box("toon", g, Vector3(0.5, 1.15, 1.4), Color("3e7680"), yaw, true)
				kit.box("toon", g + Vector3.UP * 1.15, Vector3(0.56, 0.1, 1.46), Color("c8dcd8"), yaw)
				kit.box("glow", g + Vector3.UP * 0.7 + n * 0.71, Vector3(0.24, 0.24, 0.04), Color("ff5a50") if j != i % 3 else Color("4fe0b0"), yaw)
			kit.label(["TICKETS", "WAY OUT (UP)", "MIND THE TIDE"][(i / 6) % 3], at + Vector3.UP * 2.6 + n * 0.14, yaw, 0.62, Color("f4f0e0"))
		5:
			kit.box("toon", at + Vector3.UP * 3.1 + n * 0.1, Vector3(4.8, 0.45, 0.2), SLATE, yaw)
			kit.box("glow", at + Vector3.UP * 3.24 + n * 0.2, Vector3(4.4, 0.14, 0.08), light_a.lerp(Color.WHITE, 0.3), yaw)
			var w := at + side * 1.4 + Vector3.UP * 1.9 + n * 0.25
			for q in 12:
				var d0 := side * cos(TAU * q / 12.0) + Vector3.UP * sin(TAU * q / 12.0)
				var d1 := side * cos(TAU * (q + 1) / 12.0) + Vector3.UP * sin(TAU * (q + 1) / 12.0)
				kit.beam("toon", w + d0 * 0.6, w + d1 * 0.6, 0.26, Color("f4f0e0") if q % 3 == 0 else CORAL)
			_weed(at + n * 0.5 - side * 1.2, 5)


func _disc(mid: Vector3, side: Vector3, r: float, col: Color) -> void:
	for q in 16:
		var a0 := TAU * q / 16.0
		var a1 := TAU * (q + 1) / 16.0
		kit.tri("toon", mid, mid + (side * cos(a0) + Vector3.UP * sin(a0)) * r, mid + (side * cos(a1) + Vector3.UP * sin(a1)) * r, col)


func _weed(at: Vector3, count: int) -> void:
	for j in count:
		var p := at + Vector3(kit.rng.randf_range(-0.5, 0.5), 0, kit.rng.randf_range(-0.3, 0.3))
		var mid := p + Vector3(kit.rng.randf_range(-0.2, 0.2), kit.rng.randf_range(0.4, 0.8), 0)
		kit.beam("toon", p, mid, 0.14, Color("3c7a62"))
		kit.beam("toon", mid, mid + Vector3(kit.rng.randf_range(-0.3, 0.3), kit.rng.randf_range(0.4, 1.0), 0), 0.1, Color("58a07c"))


## The sea stands halfway up every window.
func _window(at: Vector3, n: Vector3, side: Vector3, sea: float) -> void:
	var w := at + Vector3.UP * 0.7
	arch(w + n * 0.08, side, 1.75, 1.45, CORAL.darkened(0.15))
	arch(w + n * 0.1 + Vector3.UP * 0.1, side, 1.5, 1.35, Color("5cb8c0"))
	kit.quad("glow", w + n * 0.12 - side * 1.5 + Vector3.UP * 0.1, w + n * 0.12 + side * 1.5 + Vector3.UP * 0.1, w + n * 0.12 + side * 1.5 + Vector3.UP * sea, w + n * 0.12 - side * 1.5 + Vector3.UP * (sea - 0.25), Color("1f7488"))
	kit.beam("toon", w + n * 0.16, w + n * 0.16 + Vector3.UP * 2.9, 0.12, CORAL.darkened(0.15))
	kit.beam("toon", w + n * 0.16 - side * 1.5 + Vector3.UP * 1.45, w + n * 0.16 + side * 1.5 + Vector3.UP * 1.45, 0.12, CORAL.darkened(0.15))
	pool(at + n * 2.0, 1.9, light_a)


func _board(at: Vector3, n: Vector3, side: Vector3, yaw: float, i: int) -> void:
	kit.box("toon", at + Vector3.UP * 1.9 + n * 0.3, Vector3(4.6, 1.9, 0.3), SLATE, yaw)
	kit.box("glow", at + Vector3.UP * 3.8 + n * 0.3, Vector3(4.6, 0.1, 0.34), CORAL, yaw)
	for r in 3:
		var y := Vector3.UP * (2.75 - r * 0.32)
		kit.box("glow", at - side * 1.3 + y + n * 0.46, Vector3(1.6 - r * 0.2, 0.14, 0.03), Color("ffc94a"), yaw)
		kit.box("glow", at + side * 0.6 + y + n * 0.46, Vector3(0.9 + r * 0.15, 0.14, 0.03), Color("ffc94a"), yaw)
		kit.box("glow", at + side * 1.9 + y + n * 0.46, Vector3(0.4, 0.14, 0.03), Color("ff5a50") if r == i % 3 else Color("4fe0b0"), yaw)
	kit.label(["TEO SOL . . . BOARDING", "ALL SERVICES DELAYED", "PLATFORM 2: YESTERDAY", "LAST BOAT HOME 02:17"][(i / 6) % 4], at + Vector3.UP * 3.4 + n * 0.48, yaw, 0.38, Color("ffe0a0"), 1.2)


func _arena(c: Vector3) -> void:
	# the platform: dark water on three sides, mooring lights down the edge
	kit.add_material("water", "water", {"deep": Color("0a3442"), "shallow": Color("1c7484"), "foam": Color("b8fff0"), "emissive": 0.3, "scale": 0.25, "swell": 0.03})
	for s: float in [-1.0, 1.0]:
		kit.box("water", c + Vector3(s * 17.3, 0, -3), Vector3(7.4, 0.14, 24), Color.WHITE)
		kit.box("toon", c + Vector3(s * 13.4, 0, -0.2), Vector3(0.5, 0.6, 18.4), CORAL, 0, true)
		for j in 4:
			kit.cyl("toon", c + Vector3(s * 12.5, 0, -7.5 + j * 4.5), 0.3, 0.25, 1.1, SLATE, 8, true)
			kit.ball("glow", c + Vector3(s * 12.5, 1.3, -7.5 + j * 4.5), 0.25, light_a)
		kit.light(c + Vector3(s * 11, 4, -7), light_a, 2.4, 15.0)
		kit.light(c + Vector3(s * 11, 3, 5), light_b, 1.8, 14.0)
		# lamp posts that the water has reached
		for j in 2:
			var p := c + Vector3(s * 17.5, 0, -7 + j * 8)
			kit.cyl("toon", p, 0.2, 0.14, 5.0, SLATE, 8)
			kit.beam("toon", p + Vector3.UP * 5.0, p + Vector3(-s * 1.6, 5.2, 0), 0.14, SLATE)
			kit.ball("glow", p + Vector3(-s * 1.6, 4.9, 0), 0.3, Color("ffe6a8"))
			pool(p + Vector3.UP * 0.2, 2.6, Color("ffe6a8"))
	kit.box("water", c + Vector3(0, 0, -12.2), Vector3(27.4, 0.14, 5.6), Color.WHITE)
	kit.box("toon", c + Vector3(0, 0, -9.3), Vector3(27.2, 0.6, 0.5), CORAL, 0, true)
	for i in 9:
		kit.box("toon", c + Vector3(-12 + i * 3, 0.61, -9.3), Vector3(1.4, 0.03, 0.52), Color("f4f0e0"))
	for z: float in [-10.0, -3.0, 4.0]:
		truss(c + Vector3(-21, 12.4, z), c + Vector3(21, 12.4, z))
	pool(c, 7.6, Color("d0f4f0"))
	for s: float in [-1.0, 1.0]:
		_sign(c + Vector3(s * 11.5, 6.6, -14.4), s)
	_last_boat(c + Vector3(0, 0, -11.9))


func _sign(at: Vector3, s: float) -> void:
	kit.box("toon", at, Vector3(8.6, 2.9, 0.4), SLATE)
	kit.box("glow", at + Vector3.UP * 2.9, Vector3(8.6, 0.12, 0.44), CORAL)
	kit.label("DEPARTURES" if s < 0 else "ARRIVALS", at + Vector3(0, 2.2, 0.26), 0, 1.0, Color("f4f0e0"))
	for r in 3:
		if s > 0 and r > 0:
			break # nothing else ever came in
		for q in 3:
			kit.box("glow", at + Vector3(-2.6 + q * 2.6, 1.25 - r * 0.42, 0.22), Vector3([2.2, 1.5, 0.8][q], 0.2, 0.03), Color("ffc94a") if q < 2 else Color("ff5a50"))


## The last ferry never left: her bow stands over the platform, listing, lights still on.
func _last_boat(at: Vector3) -> void:
	kit.collider(at + Vector3(0, 3, -0.7), Vector3(11, 6, 4.4))
	var k := part(at, Vector3(-0.08, 0, 0.09))
	var deck := 5.2
	for s: float in [-1.0, 1.0]:
		var col := Color("8fb0b0") if s > 0 else Color("6c9096")
		var stem0 := Vector3(0, -0.6, 1.6)
		var stem1 := Vector3(0, deck + 0.6, 3.0)
		var back0 := Vector3(s * 2.6, -0.6, -2.2)
		var back1 := Vector3(s * 4.4, deck, -2.2)
		var m0 := stem0.lerp(stem1, 0.28)
		var m1 := back0.lerp(back1, 0.28)
		var band := [stem0, back0, m1, m0, CORAL.darkened(0.2)]
		var hull := [m0, m1, back1, stem1, col]
		for f: Array in [band, hull]:
			if s > 0:
				k.quad("toon", f[0], f[1], f[2], f[3], f[4])
			else:
				k.quad("toon", f[1], f[0], f[3], f[2], f[4])
		k.beam("toon", stem1, back1, 0.3, CORAL)
		for j in 3:
			var p := stem0.lerp(back0, 0.35 + j * 0.24).lerp(stem1.lerp(back1, 0.35 + j * 0.24), 0.66)
			k.ball("glow", p, 0.36, Color("fff0b0"), 1.0, 5, 10)
		# anchor chain
		k.beam("toon", Vector3(s * 1.0, 3.9, 2.3), Vector3(s * 1.6, -0.4, 3.2), 0.12, SLATE)
	k.tri("toon", Vector3(0, deck, 2.9), Vector3(4.4, deck, -2.2), Vector3(-4.4, deck, -2.2), Color("a8a090"))
	k.box("toon", Vector3(0, deck, -1.1), Vector3(5.2, 2.6, 2.0), Color("dcdccc"))
	for j in 4:
		k.box("glow", Vector3(-1.8 + j * 1.2, deck + 1.1, -0.08), Vector3(0.8, 0.9, 0.06), Color("ffe6a8"))
	k.box("toon", Vector3(0, deck + 2.6, -1.1), Vector3(5.8, 0.25, 2.5), CORAL)
	k.cyl("toon", Vector3(0, deck + 2.85, -1.3), 0.8, 0.65, 2.0, CORAL, 12)
	k.cyl("toon", Vector3(0, deck + 3.8, -1.3), 0.75, 0.72, 0.4, Color("f4f0e0"), 12)
	k.commit()
	k.root.scale = Vector3.ONE * 1.3
	_ferry = k.root


func _animate(delta: float) -> void:
	_time += delta
	if _ferry:
		_ferry.position.y = sin(_time * 0.7) * 0.16
		_ferry.rotation.z = 0.09 + sin(_time * 0.5) * 0.018
