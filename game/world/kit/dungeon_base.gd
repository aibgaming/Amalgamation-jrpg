class_name DungeonBase
extends CityBase
## Builds a dungeon from an ASCII plan and runs its gates, chests, rest stop and bosses.
## Each character is a 6 m square:
##   space solid   . floor   S start   p floor with a prop   T chest   R rest stop
##   L/l lever that opens gate G/g   1-9 enemy group   B boss door   o arena   O arena centre

const CELL := 6.0
const WALL_H := 7.0
const ARENA_H := 13.0
## The solid part of a wall goes on up past what is drawn, so nobody can jump or grapple over it.
const SOLID_H := 30.0

var plan: PackedStringArray = []
## digit -> enemy ids
var groups: Dictionary = {}
## chest contents, in reading order: [item id, count]
var loot: Array = []
## boss door character -> {id, flag, pre, post, center}
var bosses: Dictionary = {}
var wall_color := Color("5a5080")
var trim_color := Color("ffd400")
var light_a := Color("19e0ff")
var light_b := Color("ff2f8e")
## The tone walls and ceilings fall into above head height.
var shade_color := Color("1c1a2c")
var beam_color := Color("2a2740")
## Energy and reach of the lights along the passages.
var passage_light := Vector2(1.6, 11.0)
## Scene played when the final boss falls, before returning to the city.
var clear_flag := ""
var next_chapter := 0

var _start := Vector3.ZERO
var _rest_at := Vector3.ZERO
var _gates: Dictionary = {}
var _fighting: Dictionary = {}
var _tiles: Dictionary = {}
var _frozen := false
var _safe := Vector3.ZERO
var _lost := 0.0
var _drifts: Array[GPUParticles3D] = []


func _prop(_at: Vector3) -> void:
	pass


## Decorate one 6 m wall. `n` points into the room.
func _wall_decor(_at: Vector3, _n: Vector3, _i: int) -> void:
	pass


func _arena(_center: Vector3) -> void:
	pass


func cell_pos(x: int, y: int) -> Vector3:
	return Vector3(x * CELL, 0, y * CELL)


func tile(x: int, y: int) -> String:
	if y < 0 or y >= plan.size() or x < 0 or x >= plan[y].length():
		return " "
	return plan[y][x]


func _ready() -> void:
	Events.encounter_ended.connect(_on_encounter_ended)
	super()


func _is_arena(x: int, y: int) -> bool:
	return tile(x, y) in ["o", "O"]


func _materials() -> void:
	kit.add_material("hall", "hall", {"shade": shade_color})
	kit.add_material("ceiling", "hall", {"shade": shade_color, "low": -1.0, "high": 0.0, "panel": Vector2(3, 3)})
	kit.add_material("pool", "pool")
	kit.add_material("shaft", "shaft")


func _build() -> void:
	_materials()
	var chest := 0
	var wall_i := 0
	for y in plan.size():
		for x in plan[y].length():
			var c := tile(x, y)
			if c == " ":
				continue
			var at := cell_pos(x, y)
			_tiles[Vector2i(x, y)] = c
			var h := CELL * 0.5
			kit.quad("ground", at + Vector3(-h, 0, h), at + Vector3(h, 0, h), at + Vector3(h, 0, -h), at + Vector3(-h, 0, -h), Color.WHITE)
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var edge := at + Vector3(d.x, 0, d.y) * h
				var inward := Vector3(-d.x, 0, -d.y)
				if tile(x + d.x, y + d.y) == " ":
					kit.collider(edge - inward * 0.5 + Vector3.UP * SOLID_H * 0.5, Vector3(CELL, SOLID_H, 1.0), atan2(inward.x, inward.z))
					_wall(edge, inward, wall_i)
					wall_i += 1
				elif _is_arena(x, y) and not _is_arena(x + d.x, y + d.y):
					_lintel(edge, inward)
			if not _is_arena(x, y):
				_ceiling(at, x, y)
			match c:
				"S":
					_start = at
				"R":
					_rest_at = at
				"p":
					_prop(at)
				"T":
					_chest(at, chest)
					chest += 1
				"L", "l":
					_lever(at, c)
				"G", "g":
					_gate_at(x, y, c)
				"O":
					_arena(at)
			for k: String in bosses:
				if c == bosses[k].get("center", "O"):
					bosses[k]["at"] = at
			if not _is_arena(x, y):
				var tint := light_a if (x + y) % 2 == 0 else light_b
				match (x * 7 + y * 3) % 5:
					0:
						kit.light(at + Vector3(0, 4.5, 0), tint, passage_light.x, passage_light.y)
						_lamp(at, tint)
					2:
						_lamp(at, tint)
	spawn = _start + Vector3.UP * 0.1
	gate_pos = _start + Vector3(0, 0, 2.2)


func _wall(at: Vector3, n: Vector3, i: int) -> void:
	var yaw := atan2(n.x, n.z)
	var side := Vector3.UP.cross(n)
	var room := at + n * CELL * 0.5
	var h := ARENA_H if _is_arena(roundi(room.x / CELL), roundi(room.z / CELL)) else WALL_H
	kit.box("hall", at - n * 0.5, Vector3(CELL, h, 1.0), wall_color, yaw)
	kit.box("toon", at + n * 0.1, Vector3(CELL, 0.45, 0.3), beam_color, yaw)
	kit.box("toon", at + Vector3.UP * 0.45 + n * 0.1, Vector3(CELL, 0.07, 0.24), trim_color.darkened(0.25), yaw)
	kit.box("toon", at + Vector3.UP * 4.0 + n * 0.06, Vector3(CELL, 0.28, 0.2), beam_color, yaw)
	for s: float in [-1.0, 1.0]:
		kit.box("toon", at + side * s * CELL * 0.48 + n * 0.1, Vector3(0.45, h, 0.5), beam_color, yaw)
	_wall_decor(at, n, i)


## The wall over the way into an arena, which is taller than the passage.
func _lintel(at: Vector3, n: Vector3) -> void:
	kit.box("hall", at - n * 0.5 + Vector3.UP * WALL_H, Vector3(CELL, ARENA_H - WALL_H, 1.0), wall_color, atan2(n.x, n.z))
	kit.box("toon", at + n * 0.1 + Vector3.UP * (WALL_H - 0.5), Vector3(CELL, 0.7, 0.4), trim_color, atan2(n.x, n.z))


## Seen from below only, so a camera that rises through it still sees the room.
func _ceiling(at: Vector3, x: int, y: int) -> void:
	var h := CELL * 0.5
	var t := at + Vector3.UP * WALL_H
	kit.quad("ceiling", t + Vector3(-h, 0, -h), t + Vector3(h, 0, -h), t + Vector3(h, 0, h), t + Vector3(-h, 0, h), shade_color)
	var across := Vector3.RIGHT if tile(x - 1, y) == " " or tile(x + 1, y) == " " else Vector3.BACK
	var along := Vector3.BACK if across == Vector3.RIGHT else Vector3.RIGHT
	for s: float in [-1.5, 1.5]:
		kit.box("toon", t + along * s + Vector3.DOWN * 0.55, Vector3(CELL, 0.55, 0.4) if across == Vector3.RIGHT else Vector3(0.4, 0.55, CELL), beam_color)


## A hanging lamp, its shaft, and the pool it throws on the floor.
func _lamp(at: Vector3, tint: Color) -> void:
	var glow := tint.lightened(0.45)
	var top := 5.4
	kit.beam("toon", at + Vector3.UP * top, at + Vector3.UP * WALL_H, 0.08, beam_color)
	kit.cyl("toon", at + Vector3.UP * top, 0.75, 0.2, 0.45, beam_color, 10)
	kit.cyl("glow", at + Vector3.UP * (top - 0.06), 0.6, 0.6, 0.06, glow, 10)
	for i in 14:
		var d0 := Vector3(sin(TAU * i / 14.0), 0, cos(TAU * i / 14.0))
		var d1 := Vector3(sin(TAU * (i + 1) / 14.0), 0, cos(TAU * (i + 1) / 14.0))
		kit.quad("shaft", at + d0 * 2.5, at + d1 * 2.5, at + d1 * 0.6 + Vector3.UP * top, at + d0 * 0.6 + Vector3.UP * top, glow, Vector2(top, 0))
	pool(at, 3.6, glow)


## A roof girder between two points, for the open height of an arena.
func truss(a: Vector3, b: Vector3) -> void:
	var drop := Vector3.DOWN * 1.1
	kit.beam("toon", a, b, 0.3, beam_color)
	kit.beam("toon", a + drop, b + drop, 0.3, beam_color)
	var n := maxi(2, roundi(a.distance_to(b) / 2.2))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		kit.beam("toon", p + (drop if i % 2 else Vector3.ZERO), q + (Vector3.ZERO if i % 2 else drop), 0.16, beam_color)


## A glowing arch: a rectangle with half a disc on it.
func arch(at: Vector3, side: Vector3, w: float, h: float, col: Color) -> void:
	kit.quad("glow", at - side * w, at + side * w, at + side * w + Vector3.UP * h, at - side * w + Vector3.UP * h, col)
	var mid := at + Vector3.UP * h
	for i in 10:
		var a0 := PI * i / 10.0
		var a1 := PI * (i + 1) / 10.0
		kit.tri("glow", mid, mid + (side * cos(a0) + Vector3.UP * sin(a0)) * w, mid + (side * cos(a1) + Vector3.UP * sin(a1)) * w, col)


## A child node with its own kit, for a part that turns or swings. Call commit() on the kit.
func part(at: Vector3, turn := Vector3.ZERO) -> WorldKit:
	var node := Node3D.new()
	node.position = at
	node.rotation = turn
	add_child(node)
	var k := WorldKit.new(node)
	for body in node.get_children():
		body.queue_free()
	for key: String in kit.materials:
		k.materials[key] = kit.materials[key]
	return k


func pool(at: Vector3, r: float, col: Color) -> void:
	var c := at + Vector3.UP * 0.02
	kit.quad("pool", c + Vector3(-r, 0, r), c + Vector3(r, 0, r), c + Vector3(r, 0, -r), c + Vector3(-r, 0, -r), col, Vector2(r, 0))


## Small things in the air around the player: dust, chaff, embers, bubbles.
func motes(amount: int, col: Color, size: Vector2, velocity: Vector3, life: float, from := 2.5, reach := 2.5) -> GPUParticles3D:
	var q := QuadMesh.new()
	q.size = size
	var p := _particles(amount, life, q, col)
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14, reach, 14)
	pm.direction = velocity.normalized()
	pm.spread = 25.0
	pm.initial_velocity_min = velocity.length() * 0.6
	pm.initial_velocity_max = velocity.length() * 1.3
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_scale = 3.0
	p.preprocess = life
	p.visibility_aabb = AABB(Vector3(-20, -6, -20), Vector3(40, 20, 40))
	p.set_meta(&"lift", from)
	_drifts.append(p)
	return p


## A spray that keeps coming from one spot: sparks, a leak, pouring grain.
func spray(at: Vector3, dir: Vector3, amount: int, col: Color, size: Vector2, speed: float, life: float, burst := 0.0) -> GPUParticles3D:
	var q := QuadMesh.new()
	q.size = size
	var p := _particles(amount, life, q, col)
	var pm: ParticleProcessMaterial = p.process_material
	pm.direction = dir
	pm.spread = 28.0
	pm.initial_velocity_min = speed * 0.5
	pm.initial_velocity_max = speed
	pm.gravity = Vector3.DOWN * 9.0
	pm.particle_flag_align_y = true
	p.explosiveness = burst
	p.position = at
	p.visibility_aabb = AABB(Vector3(-6, -12, -6), Vector3(12, 16, 12))
	return p


func _particles(amount: int, life: float, mesh: QuadMesh, col: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	p.process_material = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	mesh.material = m
	p.draw_pass_1 = mesh
	add_child(p)
	return p


func _gate() -> void:
	var city: StringName = info()["city"] if info().has("city") else &""
	var label := "Return to " + Db.location(city).name if city else "Leave for the world map"
	add_item(gate_pos, label, func() -> void: leave(exit_dungeon))


## Enemies hold still too while someone is talking or the screen is changing.
func _freeze(on: bool) -> void:
	super(on)
	if on == _frozen or player is WorldExplorer:
		return
	_frozen = on
	var director: Object = player.get("director")
	if director and not director.get("in_encounter"):
		director.call("set_paused", on)


func exit_dungeon() -> void:
	if info().has("city"):
		WorldBridge.travel(info()["city"], "dungeon")
	else:
		WorldBridge.travel_map(place)


## Where the party goes once the last boss here is beaten.
func after_clear() -> void:
	exit_dungeon()


func _dungeon_door() -> void:
	pass


func _post_box() -> void:
	if _rest_at == Vector3.ZERO:
		return
	post_pos = _rest_at + Vector3(2.0, 0, 0)
	post_yaw = -PI / 2
	super()
	_items[-1].prompt = "Night Post: rest"


func _open_travel() -> void:
	pass


func _people() -> void:
	_place_enemies()
	show_bosses()


func _chest(at: Vector3, i: int) -> void:
	var id := "chest_%s_%d" % [place, i]
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var k := WorldKit.new(root)
	k.box("toon", Vector3.ZERO, Vector3(1.3, 0.7, 0.9), Color("3a2f5c"), 0, true)
	k.box("toon", Vector3(0, 0.25, 0), Vector3(1.36, 0.1, 0.96), trim_color)
	k.box("glow", Vector3(0, 0.45, 0.46), Vector3(0.25, 0.2, 0.05), trim_color)
	k.commit()
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.7, -0.45)
	root.add_child(lid)
	var lk := WorldKit.new(lid)
	lk.box("toon", Vector3(0, 0, 0.45), Vector3(1.34, 0.25, 0.94), trim_color.darkened(0.2))
	lk.commit()
	if WorldBridge.flag(id) or i >= loot.size():
		lid.rotation.x = -1.9
		return
	var it := add_item(at, "Open", Callable())
	it.used.connect(func() -> void:
		it.enabled = false
		WorldBridge.set_flag(id)
		GameState.add_item(loot[i][0], loot[i][1])
		Audio.play_sfx(&"chest")
		Audio.play_sfx(&"item_get")
		hud.notice("%s x%d" % [item_name(loot[i][0]), loot[i][1]])
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(lid, "rotation:x", -1.9, 0.5))


static func item_name(id: StringName) -> String:
	for table: StringName in [&"items", &"weapons", &"gear"]:
		if Db.has_def(table, id):
			return Db._get_def(table, id).name
	return String(id)


func _lever(at: Vector3, c: String) -> void:
	var id := "gate_%s_%s" % [place, c]
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var k := WorldKit.new(root)
	k.box("toon", Vector3.ZERO, Vector3(0.9, 1.1, 0.9), wall_color.lightened(0.1), 0, true)
	k.box("glow", Vector3(0, 1.1, 0), Vector3(0.7, 0.04, 0.7), light_a)
	k.commit()
	var arm := Node3D.new()
	arm.position = Vector3(0, 1.1, 0)
	arm.rotation.x = 0.7 if not WorldBridge.flag(id) else -0.7
	root.add_child(arm)
	var ak := WorldKit.new(arm)
	ak.beam("toon", Vector3.ZERO, Vector3(0, 0.8, 0), 0.12, Color("d8d0f0"))
	ak.ball("glow", Vector3(0, 0.85, 0), 0.16, trim_color)
	ak.commit()
	if WorldBridge.flag(id):
		return
	var it := add_item(at, "Pull the breaker", Callable())
	it.used.connect(func() -> void:
		it.enabled = false
		WorldBridge.set_flag(id)
		Audio.play_sfx(&"switch_on")
		Feedback.impact(&"heavy_hit")
		create_tween().set_trans(Tween.TRANS_BACK).tween_property(arm, "rotation:x", -0.7, 0.3)
		hud.notice("A gate opened")
		_open_gate("G" if c == "L" else "g"))


func _gate_at(x: int, y: int, c: String) -> void:
	var lever := "L" if c == "G" else "l"
	if WorldBridge.flag("gate_%s_%s" % [place, lever]):
		return
	var along_x := tile(x - 1, y) == " " and tile(x + 1, y) == " "
	var root := StaticBody3D.new()
	root.position = cell_pos(x, y)
	root.rotation.y = 0.0 if along_x else PI / 2
	add_child(root)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(CELL, SOLID_H, 0.6)
	cs.shape = b
	cs.position.y = SOLID_H * 0.5
	root.add_child(cs)
	var k := WorldKit.new(root)
	for i in 9:
		k.beam("toon", Vector3(-2.6 + i * 0.65, 0, 0), Vector3(-2.6 + i * 0.65, 5.5, 0), 0.16, wall_color.lightened(0.2))
	for yy: float in [1.0, 2.8, 4.6]:
		k.beam("glow", Vector3(-3, yy, 0), Vector3(3, yy, 0), 0.1, light_b)
	k.commit()
	_gates[c] = root


func _open_gate(c: String) -> void:
	if not _gates.has(c):
		return
	var g: Node3D = _gates[c]
	_gates.erase(c)
	var tw := create_tween()
	tw.tween_property(g, "position:y", -6.5, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(g.queue_free)


func enemy_level() -> int:
	return Db.location(place).enemy_level


func _place_enemies() -> void:
	var scene_path := "res://game/combat/field_enemy.tscn"
	var can_fight := ResourceLoader.exists(scene_path)
	for cell: Vector2i in _tiles:
		var c: String = _tiles[cell]
		if not groups.has(c):
			continue
		var ids: Array = groups[c]
		for i in ids.size():
			var sid := StringName("%s_%d_%d_%d" % [place, cell.x, cell.y, i])
			if GameState.is_defeated(sid):
				continue
			var e: Node3D = (load(scene_path) as PackedScene).instantiate() if can_fight else WorldProwler.new()
			e.set("enemy_id", StringName(ids[i]))
			e.set("level", maxi(1, enemy_level() + i % 2))
			e.set("spawn_id", sid)
			e.set("group_id", StringName("%s_%d_%d" % [place, cell.x, cell.y]))
			var a := TAU * i / ids.size()
			e.position = cell_pos(cell.x, cell.y) + Vector3(cos(a), 0, sin(a)) * (1.4 if ids.size() > 1 else 0.0) + Vector3.UP * 0.1
			e.rotation.y = a
			e.set_meta(&"home", e.position)
			add_child(e)


func _spawn_player() -> void:
	var path := "res://game/combat/player.tscn"
	if not ResourceLoader.exists(path):
		WorldBridge.arrival = ""
		super()
		return
	var p: Node3D = (load(path) as PackedScene).instantiate()
	p.position = spawn
	add_child(p)
	player = p
	var director: Variant = p.get("director")
	if director is Object and director.has_signal("player_defeated"):
		director.connect("player_defeated", _on_defeat)


func _on_defeat() -> void:
	_freeze(false)
	ScreenWipe.cover(self, Color("ff2a4a"), func() -> void:
		player.global_position = _start + Vector3.UP * 0.2
		player.set("velocity", Vector3.ZERO)
		if player.has_method("revive"):
			player.call("revive")
		GameState.recover_from_defeat()
		ScreenWipe.reveal(self)
		hud.notice("You wake at the entrance"))


func _process(delta: float) -> void:
	super(delta)
	if player:
		for p in _drifts:
			p.position = player.global_position + Vector3.UP * float(p.get_meta(&"lift"))
		_keep_inside(delta)
	if busy() or _fighting or player == null:
		return
	var p := player.global_position
	var t := tile(roundi(p.x / CELL), roundi(p.z / CELL))
	for k: String in bosses:
		var b: Dictionary = bosses[k]
		if t == k and not WorldBridge.flag(b["flag"]) and WorldBridge.flag(b.get("needs", "")):
			_boss(b)
			return


## Anyone who ends up outside the rooms or under the floor is put back where they last stood.
func _keep_inside(delta: float) -> void:
	if _inside(player.global_position):
		_lost = 0.0
		if player is CharacterBody3D and (player as CharacterBody3D).is_on_floor():
			_safe = player.global_position
	else:
		_lost += delta
		if _lost > 0.25:
			_lost = 0.0
			_put_back(player, _safe if _safe != Vector3.ZERO else _start)
	for e: Node in get_tree().get_nodes_in_group(&"enemies"):
		if e is CombatActor and is_ancestor_of(e) and not _inside(e.global_position):
			_put_back(e, (e as Node3D).get_meta(&"home", _start))


func _inside(p: Vector3) -> bool:
	return p.y > -2.0 and tile(roundi(p.x / CELL), roundi(p.z / CELL)) != " "


func _put_back(who: Node3D, to: Vector3) -> void:
	who.global_position = to + Vector3.UP * 0.2
	who.set("velocity", Vector3.ZERO)


func _boss(b: Dictionary) -> void:
	_fighting = b
	if not b.get("seen", false):
		b["seen"] = true
		var d := DialogueBox.play(self, b["pre"])
		if d:
			await d.finished
	start_boss(b)


func start_boss(b: Dictionary) -> void:
	_fighting = b
	var r := EncounterRequest.new()
	r.add_enemy(b["id"], enemy_level() + 2, 1.0, StringName("boss_" + b["id"]))
	r.character_id = GameState.leader_id()
	r.weapon_type = Db.weapon(GameState.active_members()[0].weapon).type
	r.arena = place
	r.bgm = &"boss"
	r.is_boss = true
	r.can_escape = false
	Encounters.start(r)


func _on_encounter_ended(_request: EncounterRequest, result: EncounterResult) -> void:
	if _fighting.is_empty():
		if result.outcome == &"defeat" and player is WorldExplorer:
			_on_defeat()
		return
	var b := _fighting
	if result.outcome != &"victory":
		_fighting = {}
		_on_defeat()
		return
	WorldBridge.set_flag(b["flag"])
	_hide_boss(b)
	await get_tree().create_timer(0.4).timeout
	var d := DialogueBox.play(self, b["post"])
	if d:
		await d.finished
	_fighting = {}
	if b["flag"] == clear_flag:
		if next_chapter > GameState.chapter:
			GameState.set_chapter(next_chapter)
		GameState.restore_party()
		leave(after_clear)


func _hide_boss(b: Dictionary) -> void:
	if is_instance_valid(b.get("model")):
		b["model"].queue_free()


## Stand each living boss in its arena.
func show_bosses() -> void:
	for k: String in bosses:
		var b: Dictionary = bosses[k]
		if WorldBridge.flag(b["flag"]) or not b.has("at") or not WorldBridge.flag(b.get("needs", "")):
			continue
		var m := Assets.enemy_model(b["id"]) if Db.has_def(&"enemies", b["id"]) else null
		if m:
			m.position = b["at"]
			m.rotation.y = PI
			add_child(m)
			m.call("play", &"idle")
			b["model"] = m
