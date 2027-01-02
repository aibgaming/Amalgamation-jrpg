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
	Events.encounter_ended.disconnect(listener)
	Settings.values[&"animations"] = &"full"
	return seen[0] if not seen.is_empty() else null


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


func test_ambush_can_be_survived() -> void:
	var result := await _play(&"ambushed", 8, ["attack"])
	check(result != null and result.outcome == &"victory", "won after an ambush")
