extends DungeonBase
## The Seam: pieces of all four cities hung in white and violet, with Ovi at the middle and Thole at the end.

var _shards: Array[Node3D] = []


func _init() -> void:
	place = &"seam"
	plan = [
		"     ooooo        ",
		"     ooooo        ",
		"     ooOoo        ",
		"     ooooo        ",
		"       Q          ",
		"       R          ",
		"       G          ",
		"   T.. . ..T      ",
		"   .5.....6.      ",
		"   L.. . ...      ",
		"      xxx         ",
		"     xxXxx        ",
		"      xxx         ",
		"       B          ",
		"  .2.  g  .3.     ",
		"  p.......l.p     ",
		"  T..  .  ..T     ",
		"       .          ",
		"  .1.  .  .4.     ",
		"  .p.......p.     ",
		"       .          ",
		"       S          ",
	]
	groups = {"1": ["seam_stray", "seam_pike", "seam_hound"], "2": ["seam_warden", "seam_flicker", "seam_flicker"], "3": ["seam_mauler", "seam_mauler"], "4": ["seam_hound", "seam_hound", "seam_stray"], "5": ["seam_warden", "seam_mauler"], "6": ["seam_flicker", "seam_pike", "seam_warden"]}
	loot = [[&"seamsplitter", 1], [&"plumbline", 1], [&"last_harvest", 1], [&"unwritten_page", 1]]
	bosses = {
		"B": {"id": &"ovi", "flag": "ovi_clear", "pre": "sm_ovi_pre", "post": "sm_ovi_post", "center": "X"},
		"Q": {"id": &"partition", "flag": "game_clear", "pre": "sm_thole_pre", "post": "sm_thole_post", "needs": "ovi_clear"},
	}
	clear_flag = "game_clear"
	if not WorldBridge.flag("ovi_clear"):
		auto_scenes = [["", "elin_in_seam", "sm_elin_join"]]
		cast = {"sm_elin_join": "elin"}
	passage_light = Vector2(2.2, 13.0)
	wall_color = Color("8a78c8")
	trim_color = Color("ffffff")
	light_a = Color("a88aff")
	light_b = Color("ffffff")


func _look() -> Dictionary:
	return {
		"sky": {"top": Color("f4f0ff"), "mid": Color("b8a0ff"), "horizon": Color("5a30c0"), "stars": 0.0, "disc_size": 0.16, "disc_dir": Vector3(0.0, 0.5, -1.0), "disc_color": Color("ffffff"), "cloud_amount": 0.4, "cloud_color": Color("e8deff")},
		"ambient": Color("b8a8ff"), "ambient_energy": 0.75, "sun": Color("fff4ff"), "sun_energy": 0.9, "sun_dir": Vector3(0.3, 1.0, 0.45),
		"fog": Color("a890f0"), "fog_begin": 30.0, "fog_end": 120.0, "fog_amount": 0.75, "glow": 0.35,
	}


func _build() -> void:
	kit.add_material("ground", "ground", {"color_a": Color("8878c4"), "color_b": Color("9a8cd4"), "tile": 3.0, "line": 0.02})
	super()
	# broken pieces of the other cities, floating around the path
	var r := kit.rng
	var mid := Vector3(42, 0, 62)
	for i in 34:
		var a := TAU * i / 34.0 + r.randf_range(-0.1, 0.1)
		var d := r.randf_range(75, 120)
		var n := Node3D.new()
		n.position = mid + Vector3(cos(a) * d, r.randf_range(-6, 30), sin(a) * d)
		n.rotation = Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, r.randf_range(-0.5, 0.5))
		add_child(n)
		_shards.append(n)
		var k := WorldKit.new(n, i)
		k.cyl("toon", Vector3(0, -7, 0), 0.2, 6.0, 7.0, Color("7a68b8"), 7)
		match i % 4:
			0:
				k.box("windows", Vector3.ZERO, Vector3(5, 16, 5), Color("6a5cc0"), 0, false, Vector2(r.randf(), 0.5), "toon")
			1:
				k.box("toon", Vector3.ZERO, Vector3(5, 3.4, 4), Color("f6ead0"))
				k.gable("toon", Vector3(0, 3.4, 0), Vector3(5, 2.6, 4), Color("d8583e"))
			2:
				k.box("toon", Vector3.ZERO, Vector3(6, 5, 6), Color("f0b060"))
				k.ball("toon", Vector3(0, 5, 0), 2.6, Color("4b3bd6"), 1.0, 6, 12)
			3:
				k.lathe("toon", Vector3.ZERO, [Vector2(1.8, 0), Vector2(1.2, 9), Vector2(1.7, 9.2), Vector2(1.7, 9.8)], Color("ffffff"), 10)
				k.box("glow", Vector3(0, 9.8, 0), Vector3(1.6, 1.6, 1.6), Color("ffe878"))
		k.commit()
		n.get_node("Collision").queue_free()


func _ceiling(_at: Vector3, _x: int, _y: int) -> void:
	pass


func _lintel(_at: Vector3, _n: Vector3) -> void:
	pass


func _lamp(_at: Vector3, _tint: Color) -> void:
	pass


func _wall(at: Vector3, n: Vector3, i: int) -> void:
	# low broken edges instead of walls, so the sky stays in view
	var yaw := atan2(n.x, n.z)
	var side := Vector3.UP.cross(n)
	for j in 4:
		var h := kit.rng.randf_range(0.5, 1.4)
		if (i + j) % 7 == 0:
			h = kit.rng.randf_range(3, 7)
		var p := at + side * (j * 1.5 - 2.25) - n * 0.3
		kit.cyl("toon", p, 0.75, 0.35 if h < 2 else 0.0, h, wall_color.lightened(kit.rng.randf_range(0, 0.35)), 5)
	kit.quad("toon", at - side * 3, at + side * 3, at + side * 3 + Vector3.DOWN * 3, at - side * 3 + Vector3.DOWN * 3, wall_color.darkened(0.2))
	kit.beam("glow", at - side * 3 + n * 0.1 + Vector3.UP * 0.03, at + side * 3 + n * 0.1 + Vector3.UP * 0.03, 0.07, Color("8a5cff"))


func _prop(at: Vector3) -> void:
	for i in 4:
		var a := TAU * i / 4.0
		kit.cyl("toon", at + Vector3(cos(a), 0, sin(a)) * 0.8, 0.5, 0.0, 2.0 + i * 0.7, Color("c8b4ff"), 5)
	kit.collider(at + Vector3.UP * 1.5, Vector3(2, 3, 2))


func _arena(c: Vector3) -> void:
	# a door with nothing behind it on either side
	var b := c + Vector3(0, 0, -13.5)
	for s: float in [-1.0, 1.0]:
		kit.box("toon", b + Vector3(s * 3.4, 0, 0), Vector3(1.2, 10, 1.2), Color("f4f0ff"))
		for q in 6:
			kit.box("glow", b + Vector3(s * (4.6 + q * 1.1), q * 1.2, 0), Vector3(0.5, 3.0, 0.3), Color("a88aff"), 0.2 * q * s)
	kit.box("toon", b + Vector3(0, 10, 0), Vector3(8, 1.2, 1.2), Color("f4f0ff"))
	kit.box("glow", b, Vector3(5.6, 10, 0.1), Color("ffffff"))
	for i in 40:
		var a0 := TAU * i / 40.0
		var a1 := TAU * (i + 1) / 40.0
		for rad: float in [6.0, 9.5]:
			kit.beam("glow", c + Vector3(cos(a0), 0.0, sin(a0)) * rad + Vector3.UP * 0.04, c + Vector3(cos(a1), 0.0, sin(a1)) * rad + Vector3.UP * 0.04, 0.12, Color("8a5cff"))



func after_clear() -> void:
	SceneRouter.travel(Ending.PATH, Color.WHITE, WorldBridge.assets_for(&"windrow"))


func _animate(delta: float) -> void:
	for i in _shards.size():
		_shards[i].rotate_y(delta * 0.03 * (1.0 if i % 2 == 0 else -1.0))
		_shards[i].position.y += sin(Time.get_ticks_msec() * 0.0005 + i) * delta * 0.5
