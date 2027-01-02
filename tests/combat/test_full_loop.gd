extends CombatHarness
## Field fight to the real battle scene and back, with real input events.


func _tap(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await steps(1)


func _win_battle() -> void:
	for i in 4000:
		if not Encounters.is_active():
			return
		var battle: Node = SceneRouter.current
		if battle.menu.active:
			await _tap(&"battle_attack")
		elif battle._targeting or battle.results.visible or battle._defeat.visible:
			await _tap(&"ui_accept")
		else:
			await steps(1)


func test_air_stun_battle_and_return() -> void:
	Settings.values[&"animations"] = &"skip"
	await open_arena()
	arena.reparent(SceneRouter._get_stage())
	SceneRouter.current = arena
	# From here on the player listens to the real controls.
	player.use_device_input = true
	var enemy := await foe(&"stray")
	enemy.spawn_id = &"loop_1"
	enemy.aggro()
	enemy.stamina = 10.0
	await _tap(&"attack_heavy")
	check(await until(func() -> bool: return enemy.is_air_stunned(), 60), "stunned by the launch")
	await until(func() -> bool: return player.state == CombatActor.State.FREE)
	await _tap(&"engage")
	check(await until(func() -> bool: return SceneRouter.current != arena, 200), "battle opens")
	check_eq(Encounters.current.opening, &"air_stun", "opening")
	check(SceneRouter.current.get("engine") != null, "it is the real battle")
	await _win_battle()
	await steps(5)
	check_eq(SceneRouter.current, arena, "back in the field")
	check(GameState.is_defeated(&"loop_1"), "enemy marked as beaten")
	check_eq(player.director.enemies.size(), 0, "and gone")
	check_eq(player.state, CombatActor.State.FREE, "player is free")
	check_eq(player.hp, float(player.member.hp), "health carried over")
	check(get_viewport().get_camera_3d() == player.camera, "field camera is back")
	check_eq(Audio.current_bgm, CombatDirector.COMBAT_BGM, "field music is back")
	var from := player.global_position
	Input.action_press(&"move_right")
	await steps(20)
	Input.action_release(&"move_right")
	check(player.global_position.distance_to(from) > 0.5, "controls work again")
	await _tap(&"attack_light")
	check_eq(player.state, CombatActor.State.ATTACK, "and attacks")
	Settings.values[&"animations"] = &"full"
	SceneRouter.current = null
	arena.queue_free()
