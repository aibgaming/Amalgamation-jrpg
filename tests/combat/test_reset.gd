extends CombatHarness


## Pressing reset over and over, with no frame, one frame or several between presses.
func test_enemies_stay_awake_after_many_resets() -> void:
	await steps(1)
	for gap in [0, 1, 3, 0, 2, 0, 0, 7, 1]:
		SceneRouter.show_scene(SceneRouter.COMBAT_ARENA)
		for i in gap:
			await get_tree().process_frame
	var room: CombatArena = SceneRouter.current
	await steps(5)
	var enemies := room.find_children("*", "CombatEnemy", true, false)
	check_eq(enemies.size(), 2, "enemies in the arena")
	for enemy: CombatEnemy in enemies:
		check(is_instance_valid(enemy.director) and enemy.director == room.player.director,
			"%s listens to the director of its own arena" % enemy.enemy_id)
		enemy.aggro()
	check_eq(room.player.director.enemies.size(), 2, "director knows both")
	var from := enemies.map(func(e: CombatEnemy) -> Vector3: return e.global_position)
	await steps(90)
	for i in enemies.size():
		check((enemies[i] as CombatEnemy).global_position.distance_to(from[i]) > 0.3, "%s moved" % enemies[i].enemy_id)
	check(not Menus.locked, "menus are free")
	check_eq(get_tree().get_nodes_in_group(&"combat_director").size(), 1, "only one arena left")


## The reset can come while time is slowed, a finisher plays or a battle is about to start.
func test_reset_during_a_deathblow() -> void:
	await steps(1)
	SceneRouter.show_scene(SceneRouter.COMBAT_ARENA)
	await steps(5)
	var old: CombatArena = SceneRouter.current
	var foe_there: CombatEnemy = old.player.director.enemies[0]
	old.player.use_device_input = false
	old.player.director.start_witch_time()
	old.player.director.begin_finisher(old.player, foe_there)
	SceneRouter.show_scene(SceneRouter.COMBAT_ARENA)
	await steps(5)
	var room: CombatArena = SceneRouter.current
	check(not Menus.locked, "menus are free")
	for enemy in room.player.director.enemies:
		check(enemy.ai_enabled and enemy.time_scale == 1.0, "enemy is awake")
