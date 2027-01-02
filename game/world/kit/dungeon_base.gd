class_name DungeonBase
extends CityBase
## Builds a dungeon from an ASCII plan and runs its gates, chests, rest stop and bosses.
## Each character is a 6 m square:
##   space solid   . floor   S start   p floor with a prop   T chest   R rest stop
##   L/l lever that opens gate G/g   1-9 enemy group   B boss door   o arena   O arena centre

const CELL := 6.0
const WALL_H := 7.0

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
## Scene played when the final boss falls, before returning to the city.
var clear_flag := ""
var next_chapter := 0

var _start := Vector3.ZERO
var _rest_at := Vector3.ZERO
var _gates: Dictionary = {}
var _fighting: Dictionary = {}
var _tiles: Dictionary = {}
var _frozen := false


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


func _build() -> void:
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
				if tile(x + d.x, y + d.y) == " ":
					_wall(at + Vector3(d.x, 0, d.y) * h, Vector3(-d.x, 0, -d.y), wall_i)
					wall_i += 1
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
			if (x * 7 + y * 3) % 5 == 0 and c not in ["O", "o"]:
				kit.light(at + Vector3(0, 4.5, 0), light_a if (x + y) % 2 == 0 else light_b, 2.2, 13.0)
	spawn = _start + Vector3.UP * 0.1
	gate_pos = _start + Vector3(0, 0, 2.2)


func _wall(at: Vector3, n: Vector3, i: int) -> void:
	var yaw := atan2(n.x, n.z)
	var side := Vector3.UP.cross(n)
	kit.box("toon", at - n * 0.5, Vector3(CELL, WALL_H, 1.0), wall_color, yaw, true)
	kit.box("toon", at + n * 0.1, Vector3(CELL, 0.5, 0.3), wall_color.darkened(0.45), yaw)
	kit.box("toon", at + Vector3.UP * (WALL_H - 0.4) + n * 0.1, Vector3(CELL, 0.5, 0.4), wall_color.lightened(0.15), yaw)
	for s: float in [-1.0, 1.0]:
		kit.box("toon", at + side * s * CELL * 0.48 + n * 0.1, Vector3(0.45, WALL_H, 0.5), wall_color.darkened(0.2), yaw)
	_wall_decor(at, n, i)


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
	b.size = Vector3(CELL, 6, 0.6)
	cs.shape = b
	cs.position.y = 3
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
	if busy() or _fighting or player == null:
		return
	var p := player.global_position
	var t := tile(roundi(p.x / CELL), roundi(p.z / CELL))
	for k: String in bosses:
		var b: Dictionary = bosses[k]
		if t == k and not WorldBridge.flag(b["flag"]) and WorldBridge.flag(b.get("needs", "")):
			_boss(b)
			return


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
