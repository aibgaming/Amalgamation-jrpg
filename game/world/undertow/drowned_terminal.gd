extends DungeonBase
## Undertow dungeon: a ferry terminal under the waterline, still announcing departures.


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
	wall_color = Color("3a7a86")
	trim_color = Color("ff9a86")
	light_a = Color("4af0e0")
	light_b = Color("ff8a76")


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("02141f"), "mid": Color("063a4a"), "horizon": Color("0c6a72"), "stars": 0.0, "disc_size": 0.1, "disc_dir": Vector3(0.1, 1.0, -0.4), "disc_color": Color("7ae8e0"), "cloud_amount": 0.25, "cloud_color": Color("0e5a66")},
		"ambient": Color("6ac0cc"), "ambient_energy": 1.0, "sun": Color("a0fff0"), "sun_energy": 1.2, "sun_dir": Vector3(-0.2, 1.0, 0.3),
		"fog": Color("06404e"), "fog_begin": 14.0, "fog_end": 62.0, "fog_amount": 0.95, "saturation": 1.0, "glow": 0.8, "glow_threshold": 0.85,
	}


func _build() -> void:
	kit.add_material("ground", "ground", {"color_a": Color("2c6672"), "color_b": Color("38808a"), "tile": 1.2, "line": 0.05, "wet": 0.6, "puddle_a": Color("4af0e0"), "puddle_b": Color("2a8aff")})
	super()
	var bub := GPUParticles3D.new()
	bub.amount = 220
	bub.lifetime = 9.0
	bub.preprocess = 9.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(45, 0.5, 48)
	pm.direction = Vector3.UP
	pm.spread = 8.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3.ZERO
	bub.process_material = pm
	var q := SphereMesh.new()
	q.radius = 0.05
	q.height = 0.1
	q.radial_segments = 6
	q.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("b0fff4")
	q.material = m
	bub.draw_pass_1 = q
	bub.position = Vector3(45, 0, 45)
	bub.visibility_aabb = AABB(Vector3(-50, -5, -50), Vector3(100, 30, 100))
	add_child(bub)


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
	match i % 4:
		0:
			for j in 3:
				var c := at + side * (j * 1.8 - 1.8) + Vector3.UP * 3.0 + n * 0.1
				kit.cyl("toon", c - Vector3.UP * 0.8, 0.01, 0.01, 0.01, trim_color, 3)
				kit.box("toon", c - Vector3.UP * 0.75, Vector3(1.5, 1.5, 0.12), trim_color, yaw)
				kit.box("glow", c - Vector3.UP * 0.6 + n * 0.05, Vector3(1.2, 1.2, 0.08), Color("0e8a9a"), yaw)
		1:
			kit.box("toon", at + Vector3.UP * 3.6 + n * 0.3, Vector3(4.2, 1.5, 0.3), Color("0c2a34"), yaw)
			kit.label(["TEO SOL . . . BOARDING", "ALL SERVICES DELAYED", "PLATFORM 2: YESTERDAY", "LAST BOAT HOME 02:17"][(i / 4) % 4], at + Vector3.UP * 4.35 + n * 0.48, yaw, 0.42, Color("ffc04a"), 1.3)
		2:
			for j in 5:
				kit.beam("toon", at + side * (j - 2) + n * 0.4, at + side * (j - 2 + sin(j * 2.0) * 0.4) + n * 0.5 + Vector3.UP * (1.2 + (j * 7 % 5) * 0.5), 0.13, Color("2aa86a"))
		3:
			kit.box("glow", at + Vector3.UP * 5.2 + n * 0.08, Vector3(4.5, 0.12, 0.08), light_a, yaw)
			kit.cyl("toon", at + n * 0.8, 0.5, 0.5, 1.0, Color("d8605a"), 10, true)
			kit.cyl("toon", at + n * 0.8 + Vector3.UP * 0.4, 0.53, 0.53, 0.2, Color("ffffff"), 10)


func _arena(c: Vector3) -> void:
	# the slipway: dark water on three sides, mooring lights down the edge
	kit.add_material("water", "water", {"deep": Color("02202e"), "shallow": Color("0a6a7a"), "foam": Color("7afff0"), "emissive": 0.5, "scale": 0.25, "swell": 0.03})
	for s: float in [-1.0, 1.0]:
		kit.box("water", c + Vector3(s * 17, 0, -2), Vector3(7, 0.1, 22), Color.WHITE)
		kit.box("toon", c + Vector3(s * 13.4, 0, -2), Vector3(0.5, 0.6, 22), trim_color, 0, true)
		for j in 5:
			kit.cyl("toon", c + Vector3(s * 12.4, 0, -11 + j * 4.5), 0.3, 0.25, 1.1, Color("0c2a34"), 8, true)
			kit.ball("glow", c + Vector3(s * 12.4, 1.3, -11 + j * 4.5), 0.25, light_a)
		kit.light(c + Vector3(s * 11, 3, -7), light_a, 3.5, 16.0)
		kit.light(c + Vector3(s * 11, 3, 5), light_b, 2.5, 14.0)
	kit.box("toon", c + Vector3(0, 5.2, -14.2), Vector3(16, 1.8, 0.5), Color("0c2a34"))
	kit.label("DEPARTURES", c + Vector3(0, 6.1, -13.9), 0, 1.3, Color("ffc04a"), 1.4)
