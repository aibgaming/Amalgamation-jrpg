extends TestCase
## Plans are solvable, the map connects, story scenes exist and every location opens.

const LOCATIONS: Array[StringName] = [&"kilowatt", &"windrow", &"ochre", &"undertow"]
const DUNGEONS: Array[StringName] = [&"substation_zero", &"hollow_granary", &"annealing_works", &"drowned_terminal", &"seam"]


func _dungeon(id: StringName) -> DungeonBase:
	return (load(Db.location(id).scene.replace(".tscn", ".gd")) as GDScript).new()


func _find(d: DungeonBase, ch: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in d.plan.size():
		for x in d.plan[y].length():
			if d.tile(x, y) == ch:
				out.append(Vector2i(x, y))
	return out


func _reach(d: DungeonBase, closed: String) -> Dictionary:
	var seen := {}
	var todo := _find(d, "S")
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var t := d.tile(c.x, c.y)
		if seen.has(c) or t == " " or closed.contains(t):
			continue
		seen[c] = true
		for s: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			todo.append(c + s)
	return seen


func test_dungeons_can_be_finished() -> void:
	for id in DUNGEONS:
		var d := _dungeon(id)
		var closed := "Gg"
		for step in 2:
			for c: Vector2i in _reach(d, closed):
				var t := d.tile(c.x, c.y)
				if t == "l":
					closed = closed.replace("g", "")
				elif t == "L":
					closed = closed.replace("G", "")
		var open := _reach(d, closed)
		for y in d.plan.size():
			for x in d.plan[y].length():
				if d.tile(x, y) != " ":
					check(open.has(Vector2i(x, y)), "%s: %s,%s is unreachable" % [id, x, y])
		var boss := _find(d, d.bosses.keys()[-1])[0]
		check(not _reach(d, "G").has(boss), "%s: boss is behind the gate" % id)
		check_eq(_find(d, "T").size(), d.loot.size(), "%s chests" % id)
		for l: Array in d.loot:
			check(d.item_name(l[0]) != String(l[0]), "%s loot %s exists" % [id, l[0]])
		for k: String in d.groups:
			check(not _find(d, k).is_empty(), "%s group %s is placed" % [id, k])
			for e: String in d.groups[k]:
				check(Db.has_def(&"enemies", StringName(e)), "%s enemy %s" % [id, e])
		for k: String in d.bosses:
			check(Db.has_def(&"enemies", d.bosses[k]["id"]), "%s boss" % id)
			for s: String in ["pre", "post"]:
				check(DialogueBox.scenes().has(d.bosses[k][s]), "scene %s" % d.bosses[k][s])
		d.free()


func test_map_connects_every_city() -> void:
	var map := WorldMap.new()
	map._mask = (load(WorldMap.ART + "walk_mask.png") as Texture2D).get_image()
	var start := Vector2i(WorldMap.place_pos(&"kilowatt") / 4.0) + Vector2i(0, 3)
	var seen := {}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if seen.has(c) or not map.can_walk(Vector2(c) * 4.0 + Vector2(2, 2)):
			continue
		seen[c] = true
		for s: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			todo.append(c + s)
	for id in WorldData.ORDER:
		check(seen.has(Vector2i(WorldMap.place_pos(id) / 4.0) + Vector2i(0, 3)), "%s can be walked to" % id)
	map.free()


func test_story_references_exist() -> void:
	var re := RegEx.create_from_string("\"((?:kw|wr|oc|ut|sm)_[a-z_0-9]+)\"")
	var set_flags := {"kilowatt_clear": true, "windrow_clear": true, "ochre_clear": true, "undertow_clear": true, "ovi_clear": true, "game_clear": true}
	for id: String in DialogueBox.scenes():
		for l: Dictionary in DialogueBox.scenes()[id]:
			if l.has("flag"):
				set_flags[l["flag"]] = true
	for id in LOCATIONS + DUNGEONS:
		var text := FileAccess.get_file_as_string(Db.location(id).scene.replace(".tscn", ".gd"))
		for m in re.search_all(text):
			var s := m.get_string(1)
			check(DialogueBox.scenes().has(s) or set_flags.has(s), "%s uses %s" % [id, s])
	for c in LOCATIONS:
		check(DialogueBox.scenes().has(c + "_locked"), c + "_locked")
	for o: Array in WorldData.OBJECTIVES:
		check(set_flags.has(o[0]), "objective %s can be met" % o[0])


func test_party_joins_with_the_story() -> void:
	WorldBridge.start_story()
	check_eq(GameState.active, [&"ivo"] as Array[StringName], "Ivo starts alone")
	WorldBridge.set_flag("join_maren")
	check_eq(GameState.active, [&"ivo", &"maren"] as Array[StringName], "Maren joins")
	for c in range(2, 6):
		check(Db.chapter(c).flags.has("story_started"), "chapter %d jump keeps the story going" % c)


func _open(id: StringName) -> CityBase:
	WorldBridge.go(id)
	await get_tree().process_frame
	await get_tree().physics_frame
	return SceneRouter.current as CityBase


func _close() -> void:
	SceneRouter.current.queue_free()
	SceneRouter.current = null
	await get_tree().process_frame


func _talk_through(tries := 400) -> void:
	for i in tries:
		var modal := get_tree().get_first_node_in_group("world_modal") as DialogueBox
		if modal == null:
			return
		modal.advance()
		if i % 20 == 0:
			await get_tree().process_frame


func test_every_location_opens() -> void:
	for id in LOCATIONS + DUNGEONS:
		GameState.new_game()
		var scene := await _open(id)
		check(scene != null and scene.player != null, "%s opens with a player" % id)
		await _close()


## Flood-fills the ground with a player-sized probe, from the spawn point outwards.
func _walkable(city: CityBase) -> Dictionary:
	const STEP := 0.6
	var space := city.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.36
	q.shape = shape
	q.collision_mask = 1 | WorldKit.RAIL
	var seen := {}
	var todo: Array[Vector2i] = [Vector2i(roundi(city.spawn.x / STEP), roundi(city.spawn.z / STEP))]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if seen.has(c) or absi(c.x) > 120 or absi(c.y) > 120:
			continue
		seen[c] = false
		q.transform.origin = Vector3(c.x * STEP, 0.9, c.y * STEP)
		if not space.intersect_shape(q, 1).is_empty():
			continue
		seen[c] = true
		for s: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			todo.append(c + s)
	return seen


func test_people_can_be_reached_and_speak() -> void:
	for id in LOCATIONS:
		GameState.new_game()
		var city := await _open(id)
		await _talk_through()
		var open := _walkable(city)
		for it in city._items:
			var ok := false
			for c: Vector2i in open:
				if open[c] and Vector2(c.x * 0.6 - it.global_position.x, c.y * 0.6 - it.global_position.z).length() < it.radius - 0.2:
					ok = true
					break
			check(ok, "%s: '%s' can be walked to" % [id, it.prompt])
			if not it.talk.is_empty():
				check(DialogueBox.scenes().has(it.current_scene()), "%s: '%s' has a line" % [id, it.prompt])
		await _close()


func test_shops_sell_real_things() -> void:
	for keeper: String in WorldData.SHOPS:
		for id: StringName in WorldData.SHOPS[keeper][1]:
			check(DungeonBase.item_name(id) != String(id), "%s sells %s" % [keeper, id])
		var found := 0
		for c in LOCATIONS:
			if FileAccess.get_file_as_string(Db.location(c).scene.replace(".tscn", ".gd")).contains("\"%s\"" % keeper):
				found += 1
		check_eq(found, 1, "%s keeps one shop" % keeper)


func test_shopkeeper_opens_the_shop_after_talking() -> void:
	WorldBridge.start_story()
	WorldBridge.set_flag("intro_done")
	var city := await _open(&"kilowatt")
	for it in city._items:
		if it.prompt == "Talk to Auntie Fuse":
			it.used.emit()
	await _talk_through()
	check(Menus.is_open() and Menus.shop != null, "shop opens")
	Menus.close()
	await get_tree().process_frame
	check(not city.busy(), "town carries on")
	await _close()


func test_boss_defeat_returns_to_the_entrance() -> void:
	WorldBridge.start_story()
	var d := await _open(&"substation_zero") as DungeonBase
	d.player.global_position = d.bosses["B"]["at"]
	d.start_boss(d.bosses["B"])
	await get_tree().process_frame
	await get_tree().process_frame
	Encounters.finish(EncounterResult.make(&"defeat"))
	await get_tree().create_timer(1.5).timeout
	check(d.player.global_position.distance_to(d.spawn) < 3.0, "woke at the entrance")
	check(not d.busy() and d._fighting.is_empty(), "can play on")
	check(not WorldBridge.flag("kilowatt_clear"), "boss still stands")
	await _close()


func test_boss_victory_advances_the_chapter() -> void:
	GameState.new_game()
	WorldBridge.start_story()
	WorldBridge.set_flag("join_maren")
	var d := await _open(&"substation_zero") as DungeonBase
	d.start_boss(d.bosses["B"])
	await get_tree().process_frame
	await get_tree().process_frame
	check(Encounters.is_active(), "boss battle started")
	check(Encounters.current.is_boss, "flagged as a boss")
	Encounters.finish(EncounterResult.make(&"victory", &"ivo"))
	await get_tree().create_timer(0.6).timeout
	await _talk_through()
	await get_tree().create_timer(1.0).timeout
	check(WorldBridge.flag("kilowatt_clear"), "flag set")
	check_eq(GameState.chapter, 2, "chapter")
	check(WorldBridge.is_unlocked(&"windrow"), "Windrow unlocked")
	await _arrive(&"kilowatt")
	check_eq(GameState.location, &"kilowatt", "back in the city")
	await _close()


func test_crowd_paths_do_not_cross_walls() -> void:
	for c: StringName in [&"kilowatt", &"windrow", &"ochre", &"undertow"]:
		SceneRouter.go_to_location(c)
		for i in 4:
			await get_tree().physics_frame
		var city: CityBase = SceneRouter.current
		var space := city.get_world_3d().direct_space_state
		for p in city.crowd_paths.size():
			var path: Array = city.crowd_paths[p]
			for i in path.size():
				var q := PhysicsRayQueryParameters3D.create(path[i] + Vector3.UP * 0.6, path[(i + 1) % path.size()] + Vector3.UP * 0.6)
				q.exclude = [city.player.get_rid()]
				var hit := space.intersect_ray(q)
				check(hit.is_empty(), "%s path %d leg %d is blocked at %s" % [c, p, i, hit.get("position", "")])


## Waits in real time, because loading does not follow the tests' fixed clock.
func _arrive(id: StringName) -> void:
	var until := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < until and (GameState.location != id or SceneRouter.travelling):
		await get_tree().process_frame


func test_hero_sprite_frames_do_not_touch() -> void:
	for id in WorldBridge.JOIN_ORDER:
		var img := (load(WorldMap.ART + id + ".png") as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		check(img.get_size() == Vector2i(14 * 24, 4 * 32), "%s sheet size" % id)
		for x in range(0, img.get_width(), 24):
			for y in img.get_height():
				check(img.get_pixel(x, y).a == 0.0 or x == 0 or img.get_pixel(x - 1, y).a == 0.0, "%s frames touch at %d,%d" % [id, x, y])


func test_map_routes_stay_on_land() -> void:
	GameState.new_game()
	SceneRouter.show_scene(SceneRouter.WORLD_MAP)
	await get_tree().process_frame
	var map: WorldMap = SceneRouter.current
	for a in WorldData.ORDER:
		for b in WorldData.ORDER:
			var r := map.find_route(WorldMap.place_pos(a) + Vector2(0, 10), WorldMap.place_pos(b) + Vector2(0, 10))
			check(r[-1].distance_to(WorldMap.place_pos(b)) < 11.0, "%s to %s arrives" % [a, b])
			for d in range(0, int(WorldMap.length_of(r)), 4):
				if not map.can_walk(WorldMap.sample(r, d)):
					check(false, "%s to %s leaves the land at %s" % [a, b, WorldMap.sample(r, d)])
					break


func test_clicking_a_city_runs_there() -> void:
	GameState.new_game()
	GameState.unlocked_locations.assign([&"kilowatt", &"windrow"])
	WorldBridge.go_map(&"kilowatt")
	await get_tree().process_frame
	var map: WorldMap = SceneRouter.current
	map.ask_travel(&"ochre")
	check(map.find_children("*", "TravelConfirm", true, false).is_empty(), "a closed city cannot be travelled to")
	map.ask_travel(&"windrow")
	var ask: TravelConfirm = map.find_children("*", "TravelConfirm", true, false)[0]
	ask.answer(false)
	check(not map.leaving(), "saying no stays on the map")
	await get_tree().create_timer(0.3).timeout
	map.ask_travel(&"windrow")
	(map.find_children("*", "TravelConfirm", true, false)[0] as TravelConfirm).answer(true)
	check(map.leaving(), "saying yes sets off")
	await _arrive(&"windrow")
	check(GameState.location == &"windrow", "the run ends inside the city")
	check(SceneRouter.current is CityBase, "the city scene is open")


func test_elin_is_a_guest_then_joins() -> void:
	GameState.new_game()
	WorldBridge.start_story()
	for f in ["join_maren", "join_bram", "join_samira"]:
		WorldBridge.set_flag(f)
	check_eq(WorldBridge.guest(), &"", "no guest at first")
	WorldBridge.set_flag("elin_aboard")
	check_eq(WorldBridge.guest(), &"elin", "guest on the ferry")
	check_eq(WorldBridge.walkers().size(), 5, "walks behind the four")
	WorldBridge.set_flag("undertow_clear")
	check_eq(WorldBridge.guest(), &"", "leaves after the ferry")
	WorldBridge.set_flag("elin_in_seam")
	check_eq(WorldBridge.guest(), &"elin", "guest in the Seam")
	WorldBridge.set_flag("join_elin")
	check(WorldBridge.has_joined(&"elin"), "joins for good")
	check_eq(WorldBridge.guest(), &"", "no longer a guest")
	check_eq(WorldBridge.party().size(), 4, "the party stays at four")


func test_dialogue_speakers() -> void:
	for id: String in DialogueBox.scenes():
		for l: Dictionary in DialogueBox.scenes()[id]:
			check(l.get("mood", "auto") in ["auto", "angry", "hurt", "closed", "smile", "shout"], "%s: mood %s" % [id, l.get("mood", "")])
	GameState.new_game()
	var d := DialogueBox.play(self, "sm_ovi_post")
	await _frames(2)
	while d._panel.speaker != "Ovi":
		d._panel.shown = d._panel.text.length()
		d.advance()
	check(d._stages[d._panel.front].who == &"ovi", "the speaker is on stage")
	d._panel.shown = d._panel.text.length()
	d.advance()
	check(d._stages[d._panel.front].who == &"ivo", "the next speaker takes over")
	await _frames(40)
	check(d._stages[1 - d._panel.front].process_mode == Node.PROCESS_MODE_DISABLED, "the last speaker stops costing time")
	while d._panel.choices.is_empty():
		d._panel.shown = d._panel.text.length()
		d.advance()
	d._panel.shown = d._panel.text.length()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = d._panel.choice_rect(1).get_center()
	var before := d.index
	d._mouse(click)
	check(d.index > before and d._panel.choice == 0, "clicking an answer picks it")
	d._close()
	await _frames(30)
	check(not is_instance_valid(d), "the box leaves")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_party_keeps_out_of_the_lens() -> void:
	GameState.new_game()
	for f in ["story_started", "intro_done", "join_maren", "join_bram", "join_samira", "ut_arrive"]:
		WorldBridge.set_flag(f)
	WorldBridge.go(&"undertow")
	await _frames(5)
	var city := get_tree().get_first_node_in_group("player").get_parent() as CityBase
	var p := city.player as WorldExplorer
	p._swoop = 1.0
	for w: Dictionary in city._walkers:
		check(w["fig"].global_position.distance_to(p.global_position) > 6.0, "nobody stands on the arrival spot")
	check(p.followers.size() == 3, "three companions")
	Input.action_press(&"move_forward")
	await _frames(150)
	Input.action_release(&"move_forward")
	check(p.figure.speed > 5.0, "the party runs: %.1f" % p.figure.speed)
	for f: WorldFigure in p.followers:
		check(f.visual.weapon == "none", f.id + " has the weapon put away")
		var behind := (Basis(Vector3.UP, p.yaw).inverse() * (f.global_position - p.global_position)).z
		check(absf(behind) < 3.2, "%s keeps up: %.2f behind" % [f.id, behind])


func test_ending_can_be_skipped() -> void:
	GameState.new_game()
	WorldBridge.start_story()
	SceneRouter.show_scene(Ending.PATH)
	await _frames(10)
	var ending := SceneRouter.current as Ending
	check(ending != null and ending.phase == "kilowatt", "starts in Kilowatt")
	check(Menus.locked, "no pause menu over the ending")
	var press := InputEventAction.new()
	press.action = &"ui_cancel"
	press.pressed = true
	ending._unhandled_input(press)
	await _frames(5)
	check(not SceneRouter.travelling, "the first press only asks")
	ending._unhandled_input(press)
	check(SceneRouter.travelling, "the second press leaves")
	while SceneRouter.travelling:
		await get_tree().process_frame
	check(SceneRouter.current is WorldMap, "on the world map")
	await _frames(3)
	check(not Menus.locked, "menus work again")


func test_companions_stay_on_the_boards() -> void:
	GameState.new_game()
	for f in ["story_started", "intro_done", "join_maren", "join_bram", "join_samira", "ut_arrive"]:
		WorldBridge.set_flag(f)
	WorldBridge.go(&"undertow")
	await _frames(5)
	var p := get_tree().get_first_node_in_group("player") as WorldExplorer
	var city: Node = p.get_parent()
	p._swoop = 1.0
	var wet := {}
	# Down the pier, round the harbour and out along a side walk.
	for leg: Array in [[0.0, 330], [PI / 2, 200], [0.0, 160], [-PI / 2, 200], [PI, 120]]:
		p.yaw = leg[0]
		Input.action_press(&"move_forward")
		for i in leg[1]:
			await get_tree().physics_frame
			for f: WorldFigure in p.followers:
				var at := f.global_position
				if not city.board(roundi(at.x / 4.0) + 12, roundi((at.z - city.ROW0) / 4.0)):
					wet[f.id] = at
		Input.action_release(&"move_forward")
	check(wet.is_empty(), "nobody walks on water: %s" % wet)


func test_new_game_opens_with_the_prologue() -> void:
	MenuFlow.new_game()
	while SceneRouter.travelling:
		await get_tree().process_frame
	var seen := {}
	var ivo_seen := false
	for i in 20000:
		await get_tree().process_frame
		var reel := SceneRouter.current as Prologue
		if reel:
			seen[reel.phase] = true
			if i % 30 == 0:
				reel.stepped.emit()
		elif not SceneRouter.travelling:
			break
	check_eq(seen.keys(), ["skies", "joined", "left", "courier"], "the whole prologue plays")
	var city := SceneRouter.current as CityBase
	check(city != null and city.place == &"kilowatt", "on to Kilowatt")
	check(is_instance_valid(city._face_cam) and city._face_cam.current, "the first shot is of Ivo's face")
	for i in 3000:
		await get_tree().process_frame
		var modal := get_tree().get_first_node_in_group("world_modal") as DialogueBox
		if modal:
			ivo_seen = true
			modal.advance()
		elif ivo_seen and not is_instance_valid(city._face_cam) and city.player.camera.current:
			break
	check(WorldBridge.flag("intro_done"), "the first scene plays")
	check(city.player.camera.current, "the camera goes back behind Ivo")


## Nobody may stay outside the rooms of a dungeon, whoever or whatever put them there.
func test_falling_out_of_a_dungeon_brings_you_back() -> void:
	for id: StringName in [&"substation_zero", &"hollow_granary", &"annealing_works", &"drowned_terminal", &"seam"]:
		await _open(id)
		var d: DungeonBase = SceneRouter.current
		await _frames(20)
		var stood := d.player.global_position
		for out: Vector3 in [Vector3(-60, 1, -60), stood + Vector3.DOWN * 12]:
			d.player.global_position = out
			await _frames(40)
			check(d._inside(d.player.global_position), "%s: still outside after %s" % [id, out])
			check(d.player.global_position.distance_to(stood) < 2.0, "%s: put back far from where the hero stood" % id)
		# a jump or a grapple cannot clear a wall: it is solid far above what is drawn
		var space := d.get_world_3d().direct_space_state
		for cell: Vector2i in d._tiles:
			for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if d.tile(cell.x + dir.x, cell.y + dir.y) != " ":
					continue
				var from := d.cell_pos(cell.x, cell.y) + Vector3.UP * 20.0
				var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3(dir.x, 0, dir.y) * 6.0, CombatActor.LAYER_WORLD)
				check(not space.intersect_ray(ray).is_empty(), "%s: open above the wall at %s" % [id, cell])
		await _close()


## From wherever the leader can stand, the close view of a townsperson has nothing in the way.
func test_talk_camera_sees_every_townsperson() -> void:
	for id in LOCATIONS:
		GameState.new_game()
		for flag: String in ["story_started", "intro_done", "elin_aboard"]:
			WorldBridge.set_flag(flag)
		var city := await _open(id)
		await _talk_through()
		var leader: WorldExplorer = city.player
		leader.set_physics_process(false)
		for it in city._items:
			if it.talk.is_empty() or SpeakerStage.has_model(it.figure.id):
				continue
			var stood := 0
			for a in 8:
				var dir := Vector3.BACK.rotated(Vector3.UP, TAU * a / 8.0)
				var at := it.global_position + dir * 1.8
				if leader._beside(it.global_position + dir * 0.4, dir * 1.4).distance_to(at) > 0.1:
					continue
				stood += 1
				leader.global_position = at
				var cam := TalkCamera.start(city, it.figure, "", null)
				check_eq(cam.open_rays, TalkCamera.RAYS, "%s: clear view in '%s' from side %d" % [id, it.prompt, a])
				cam.free()
			check(stood >= 2, "%s: room to stand in '%s'" % [id, it.prompt])
		await _close()


func test_talk_camera_comes_and_goes() -> void:
	WorldBridge.start_story()
	WorldBridge.set_flag("intro_done")
	var city := await _open(&"kilowatt")
	await _talk_through()
	var leader: WorldExplorer = city.player
	for who: String in ["the off-duty guard", "Auntie Fuse"]:
		var it: WorldInteractable = city._items.filter(func(i: WorldInteractable) -> bool: return i.prompt == "Talk to " + who)[0]
		for a in 8:
			var dir := Vector3.BACK.rotated(Vector3.UP, TAU * a / 8.0)
			leader.global_position = it.global_position + dir * 0.9 + Vector3.UP * 0.1
			if leader._beside(leader.global_position, dir).distance_to(leader.global_position) > 0.9:
				break
		await _frames(5)
		it.used.emit()
		check(city.talk_cam.current, "%s: the close view takes over" % who)
		await _frames(50)
		check(leader.global_position.distance_to(it.global_position) > 1.2, "%s: the leader steps back" % who)
		var ahead := -leader.figure.global_basis.z
		check(ahead.dot((it.global_position - leader.global_position).normalized()) > 0.9, "%s: the leader looks at them" % who)
		await _talk_through()
		if who == "Auntie Fuse":
			await _frames(50)
			check(Menus.shop != null and city.talk_cam.current, "the view stays on the keeper while the shop is open")
			Menus.close()
		await _frames(50)
		check(leader.camera.current, "%s: the view goes back behind the leader" % who)
		check(not is_instance_valid(city.talk_cam), "%s: the close camera is gone" % who)
	await _close()
