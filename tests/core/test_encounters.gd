extends TestCase


func test_field_survives_a_battle() -> void:
	var field := Node3D.new()
	field.set_meta(&"marker", 42)
	SceneRouter._get_stage().add_child(field)
	SceneRouter.current = field
	var seen := []
	var listener := func(_request, result): seen.append(result)
	Events.encounter_ended.connect(listener)
	var request := EncounterRequest.new()
	request.opening = &"air_stun"
	request.add_enemy(&"stray", 3, 0.5, &"kilowatt_1")
	Encounters.start(request)
	await get_tree().process_frame
	await get_tree().process_frame
	check(not field.is_inside_tree(), "field is set aside")
	check_eq(request.bonus_turns(), 1, "air stun gives a turn")
	var money := GameState.money
	var result := EncounterResult.make(&"victory", &"ivo")
	Encounters.grant(result)
	Encounters.finish(result)
	check(field.is_inside_tree(), "field is back")
	check_eq(field.get_meta(&"marker"), 42, "with its state")
	check_eq(seen.size(), 1, "announced once")
	check_eq(GameState.money, money + Db.enemy(&"stray").money_at(3), "paid once")
	check(GameState.is_defeated(&"kilowatt_1"), "spawn marked")
	check(not Encounters.is_active(), "closed")
	Events.encounter_ended.disconnect(listener)
	SceneRouter.current = null
	field.queue_free()
