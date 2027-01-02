extends TestCase
## Plays real battles through battle.tscn with real input events.


func _press(action: StringName) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
	await get_tree().process_frame


func _play(opening: StringName, heroes_level: int, commands: Array) -> EncounterResult:
	Settings.values[&"animations"] = &"skip"
	for m: PartyMember in GameState.members.values():
		m.set_level(heroes_level)
	var seen: Array[EncounterResult] = []
	var listener := func(_r: EncounterRequest, result: EncounterResult) -> void: seen.append(result)
	Events.encounter_ended.connect(listener)
	var r := EncounterRequest.new()
	r.opening = opening
	r.character_id = &"maren"
	r.arena = &"windrow"
	r.add_enemy(&"stray", 3).add_enemy(&"hound", 3)
	Encounters.start(r)
	await get_tree().process_frame
	await get_tree().process_frame
	var battle: Node = SceneRouter.current
	await _fight_on(battle, seen, commands)
	Events.encounter_ended.disconnect(listener)
	Settings.values[&"animations"] = &"full"
	return seen[0] if not seen.is_empty() else null


func _fight_on(battle: Node, seen: Array[EncounterResult], commands: Array) -> void:
	var turn := 0
	for i in 4000:
		if not seen.is_empty():
			break
		if battle.menu.active:
			await _press(StringName("battle_" + commands[turn % commands.size()]))
			if battle.menu.active:
				await _press(&"ui_accept")
			turn += 1
		elif battle.list.active or battle._targeting or battle.results.visible or battle._defeat.visible:
			await _press(&"ui_accept")
		else:
			await get_tree().process_frame


func test_win_with_every_command() -> void:
	var xp := GameState.member(&"ivo").xp
	var result := await _play(&"air_stun", 3, ["defend", "shoot", "skill", "attack", "item"])
	check(result != null and result.outcome == &"victory", "the battle can be won with the controls")
	check(GameState.member(&"ivo").xp > xp or GameState.member(&"ivo").level > 3, "XP was granted")
	# Hit-stop runs on the wall clock, which the fixed test clock outruns.
	var deadline := Time.get_ticks_msec() + 1000
	while Engine.time_scale != 1.0 and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check_eq(Engine.time_scale, 1.0, "normal speed afterwards")


func _mouse(at: Vector2, button := 0) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	get_viewport().push_input(move, true)
	if button:
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = button
			e.pressed = down
			e.position = at
			get_viewport().push_input(e, true)
	await get_tree().process_frame


func test_mouse_can_choose_everything() -> void:
	Settings.values[&"animations"] = &"skip"
	var r := EncounterRequest.new()
	r.opening = &"air_stun"
	r.character_id = &"ivo"
	r.arena = &"windrow"
	r.add_enemy(&"stray", 3).add_enemy(&"hound", 3)
	Encounters.start(r)
	await get_tree().process_frame
	await get_tree().process_frame
	var battle: Node = SceneRouter.current
	for i in 1500:
		if battle.menu.active:
			break
		await get_tree().process_frame
	check(battle.menu.active, "the menu opens")
	# Let the camera and the menu settle beside the hero.
	for i in 90:
		await get_tree().process_frame
	var menu: CommandMenu = battle.menu
	var on := func(c: Control, p: Vector2) -> Vector2: return c.get_global_transform_with_canvas() * p
	var skill_row := Vector2(menu.tall_at(CommandMenu.STEP) + 120, CommandMenu.STEP + 30)
	await _mouse(on.call(menu, skill_row))
	check_eq(menu.command(), "skill", "pointing readies a command")
	await _mouse(on.call(menu, skill_row), MOUSE_BUTTON_LEFT)
	check(battle.list.active, "a click opens the skills")
	await _mouse(Vector2.ZERO, MOUSE_BUTTON_RIGHT)
	check(menu.active, "the right button goes back")
	for i in 60:
		await get_tree().process_frame
	await _mouse(on.call(menu, Vector2(menu.tall_at(0) + 120, 30)), MOUSE_BUTTON_LEFT)
	check(battle._targeting, "attack asks for a target")
	for i in 90:
		await get_tree().process_frame
	var spot := func(i: int) -> Vector2: return battle.camera.unproject_position(battle.actor(battle._targets[i]).center())
	var other: int = 1 - battle._target_index
	await _mouse(spot.call(other))
	check_eq(battle._target_index, other, "pointing picks a foe")
	for i in 90:
		await get_tree().process_frame
	await _mouse(spot.call(other), MOUSE_BUTTON_LEFT)
	check(not battle._targeting, "a click attacks")
	var seen: Array[EncounterResult] = []
	var listener := func(_r: EncounterRequest, result: EncounterResult) -> void: seen.append(result)
	Events.encounter_ended.connect(listener)
	await _fight_on(battle, seen, ["attack"])
	Events.encounter_ended.disconnect(listener)
	check(not seen.is_empty(), "the battle still ends")
	Settings.values[&"animations"] = &"full"


func test_ambush_can_be_survived() -> void:
	var result := await _play(&"ambushed", 8, ["attack"])
	check(result != null and result.outcome == &"victory", "won after an ambush")


func test_cut_in_shows_and_clears() -> void:
	for id: StringName in [&"ivo", &"maren", &"bram", &"samira"]:
		var art := Assets.splash(id, &"cutin")
		check(art != null, "%s has cut-in art" % id)
		var cut := CutIn.new()
		cut.size = Vector2(1920, 1080)
		add_child(cut)
		cut.open(art, UiKit.PAPER)
		check(cut.visible, "the cut-in shows")
		cut._process(0.0)
		var deadline := Time.get_ticks_msec() + 3000
		while cut.visible and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		check(not cut.visible, "the cut-in clears itself")
		cut.queue_free()


func test_everyone_has_a_model_that_can_fight() -> void:
	var models := {}
	for id: StringName in GameState.members:
		models[id] = Assets.character_model(id)
	for id: StringName in Db.ids(&"enemies"):
		models[id] = Assets.enemy_model(id)
		if Db.enemy(id).weight == &"boss":
			for clip: String in ["intro", "phase"]:
				check(not models[id].clip_info(clip).is_empty(), "%s can %s" % [id, clip])
	for id: StringName in models:
		check(not models[id] is StandInVisual, "%s has a model" % id)
		for clip: String in ["battle_idle", "ready_attack", "attack", "cast", "hit"]:
			check(not models[id].clip_info(clip).is_empty(), "%s can %s" % [id, clip])
		models[id].free()
